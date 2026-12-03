// A nested object the backend sends as `null` must not fail the whole response.
//
// The spec declares these objects non-null, the backend still sends `null`: an
// animal with no applicant or curator, a drug row without its drug, a membership
// without a user. The preprocessor (`tool/preprocess_openapi.dart`) relaxes the
// spec before generation; these tests pin what that relaxation has to achieve
// in the generated `fromJson`, so a generator upgrade that drops it is caught
// here and not as an empty screen.
import 'package:core/api.dart';
import 'package:core/api/src/animals_client_barrel.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/animals_fixtures.dart';

class _ListOnlyClient implements AnimalsClient {
  _ListOnlyClient(this.page);

  final PaginatedAnimalReadList page;

  @override
  Future<PaginatedAnimalReadList> v1AnimalsList({
    Map<String, Object?>? extra,
    CancelToken? cancelToken,
    Options? options,
    int? xCurrentShelter,
    int? limit,
    int? offset,
    String? ordering,
    String? search,
  }) async => page;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('animals list', () {
    test('an animal without an applicant, a curator or a species does not break the page', () async {
      final unassigned = fullAnimalJson()
        ..['id'] = 777
        ..['applicant'] = null
        ..['curator'] = null
        ..['spec'] = null;
      final page = PaginatedAnimalReadList.fromJson(<String, dynamic>{
        'count': 2,
        'next': null,
        'previous': null,
        'results': [fullAnimalJson(), unassigned],
      });

      final animals = await AnimalApiAdapter(_ListOnlyClient(page), Dio()).list();

      expect(animals, hasLength(2));
      expect(animals.first.applicant, isNotNull);
      expect(animals.last.id, 777);
      expect(animals.last.applicant, isNull);
      expect(animals.last.curator, isNull);
    });

    test('an image without thumbnails parses', () {
      final image = AnimalImageRead.fromJson(<String, dynamic>{'id': 5, 'is_primary': true, 'image': null});

      expect(image.image, isNull);
    });
  });

  test('a drug row without its drug parses', () {
    expect(ShelterDrug.fromJson(<String, dynamic>{'id': 1, 'drug': null}).drug, isNull);
  });

  test("today's execution without its prescription parses", () {
    expect(PrescriptionExecutionToday.fromJson(<String, dynamic>{'id': 1, 'prescription': null}).prescription, isNull);
  });

  test('a short prescription without its animal parses', () {
    expect(PrescriptionShort.fromJson(<String, dynamic>{'id': 1, 'animal': null}).animal, isNull);
  });

  test('a shelter membership without a user or a shelter parses', () {
    expect(UserSheltersAdminSerializers.fromJson(<String, dynamic>{'id': 1, 'user': null}).user, isNull);
    expect(UserShelterAdminSerializers.fromJson(<String, dynamic>{'id': 1, 'shelter': null}).shelter, isNull);
  });
}
