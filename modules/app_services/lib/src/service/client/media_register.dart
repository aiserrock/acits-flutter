import 'dart:typed_data';

import 'package:core/domain.dart' show Failure, Result, Shelter;
import 'package:animals/animals.dart' show AnimalRepository, CurrentShelterProvider;
import 'package:applicants/applicants.dart' show StaffService;
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:media/media.dart';
import 'package:prescriptions/prescriptions.dart' show PrescriptionService;
import 'package:util/util.dart' show Log;

import 'package:app_services/src/service/auth/auth_service.dart';
import 'package:app_services/src/service/document/doc_exporter/doc_exporter.dart';
import 'package:app_services/src/service/document/pdfjs_ready/pdfjs_ready.dart';

/// DI-модуль медиа-фичи: собирает [DocumentRepository] модуля (поверх
/// `AnimalRepository` + `CurrentShelterProvider` из модуля animals), мостит
/// платформенные порты модуля (экспорт документа, готовность pdf.js, доступ к
/// приютам) к инфраструктуре приложения и собирает [SearchDeps] для generic-
/// поиска. Зеркалит паттерн prescriptions_register / animals_port_bridges.
@module
abstract class MediaRegister {
  @injectable
  DocumentRepository documentRepository(AnimalRepository repository, CurrentShelterProvider shelterProvider) =>
      DocumentRepository(repository, shelterProvider);

  /// Зависимости generic-поиска, собранные из data-слоя фич. Резолвится в
  /// роутере приложения и передаётся в `Search.byTypeKey` — модуль не тянет getIt.
  @injectable
  SearchDeps searchDeps(
    AnimalRepository animalRepository,
    StaffService staffService,
    PrescriptionService prescriptionService,
    MediaShelterProvider shelterProvider,
  ) => SearchDeps(
    animalRepository: animalRepository,
    staffService: staffService,
    prescriptionService: prescriptionService,
    shelterProvider: shelterProvider,
  );
}

/// Реализация порта экспорта документа [DocExporterPort] поверх платформенного
/// [DocExporter] приложения (io/web conditional import уже внутри него).
@Injectable(as: DocExporterPort)
class AppDocExporter implements DocExporterPort {
  AppDocExporter() : _exporter = DocExporter();

  final DocExporter _exporter;

  @override
  Future<void> share(
    Uint8List bytes, {
    required String fileName,
    String mimeType = 'application/pdf',
    String? text,
    String? subject,
  }) => _exporter.share(bytes, fileName: fileName, mimeType: mimeType, text: text, subject: subject);

  @override
  Future<void> download(Uint8List bytes, {required String fileName, String mimeType = 'application/pdf'}) =>
      _exporter.download(bytes, fileName: fileName, mimeType: mimeType);
}

/// Реализация порта готовности pdf.js [PdfjsReadyPort] поверх платформенного
/// [PdfjsReady] приложения (conditional import web/stub).
@Injectable(as: PdfjsReadyPort)
class AppPdfjsReady implements PdfjsReadyPort {
  const AppPdfjsReady();

  @override
  Future<void> ensure() => PdfjsReady.ensure();
}

/// Реализация порта [ImageBytesLoader]: отдельный «голый» Dio. Presigned
/// S3-URL самодостаточен, интерцепторы и API-база основного клиента здесь
/// только помешали бы.
@Injectable(as: ImageBytesLoader)
class DioImageBytesLoader implements ImageBytesLoader {
  DioImageBytesLoader() : _dio = Dio();

  final Dio _dio;

  @override
  Future<Uint8List?> load(String url) async {
    try {
      final resp = await _dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      final data = resp.data;
      if (resp.statusCode != 200 || data == null) {
        Log.warning('Download image failed: ${resp.statusCode}');
        return null;
      }
      return Uint8List.fromList(data);
    } catch (e, s) {
      Log.error('Download image error', e, s);
      return null;
    }
  }
}

/// Текущий приют и список всех приютов из [AuthService] для generic-поиска
/// животных (скоупинг) и приютов (выбор).
@Injectable(as: MediaShelterProvider)
class AuthServiceMediaShelter implements MediaShelterProvider {
  const AuthServiceMediaShelter(this._authService);

  final AuthService _authService;

  @override
  int? get currentShelterId => _authService.currentShelterId;

  @override
  Future<Result<Failure, List<Shelter>>> getAllShelterList({int limit = 25, int offset = 0, String? searchRequest}) =>
      _authService.getAllShelterList(limit: limit, offset: offset, searchRequest: searchRequest);
}
