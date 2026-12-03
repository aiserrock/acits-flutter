import 'dart:async';
import 'package:injectable/injectable.dart';
import 'package:observability/observability.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_services/src/service/storage/storage_keys.dart';

const _isFirstKey = StorageKeys.isFirstLaunch;
const _currentShelterKey = StorageKeys.currentShelterId;
const _collectionEnabledKey = StorageKeys.collectionEnabled;

@injectable
class PreferenceStorage implements CollectionPreferenceStore {
  PreferenceStorage(this._sp);

  final SharedPreferences _sp;

  bool? get isFirstLaunch => _sp.getBool(_isFirstKey);

  set isFirstLaunch(bool? isFirst) => _sp.setBool(_isFirstKey, isFirst ?? false);

  /// ID выбранного приюта — для автовхода без экрана выбора. Не секрет, поэтому
  /// SharedPreferences (а не secure storage).
  int? get currentShelterId => _sp.getInt(_currentShelterKey);

  // SharedPreferences обновляет значение в памяти сразу, поэтому чтение после
  // записи согласовано; на диск запись уходит в фоне.
  set currentShelterId(int? id) {
    if (id == null) {
      unawaited(_sp.remove(_currentShelterKey));
    } else {
      unawaited(_sp.setInt(_currentShelterKey, id));
    }
  }

  @override
  bool? readCollectionEnabled() => _sp.getBool(_collectionEnabledKey);

  @override
  Future<void> writeCollectionEnabled(bool enabled) => _sp.setBool(_collectionEnabledKey, enabled);
}
