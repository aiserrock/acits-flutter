import 'dart:typed_data';

import 'package:util/util.dart';
import 'package:animals/animals.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media/media.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements AnimalRepository {}

class _MockShelter extends Mock implements CurrentShelterProvider {}

class _MockLoader extends Mock implements ImageBytesLoader {}

Animal _animalWithImages() => const Animal(
  id: 501,
  name: 'Барсик',
  shelterId: 50,
  status: AnimalStatus.inTheShelter,
  images: [
    AnimalImage(id: 9001, small: 's1', isPrimary: true),
    AnimalImage(id: 9002, small: 's2'),
  ],
  attributes: {},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockRepo repo;
  late _MockShelter shelter;
  late _MockLoader loader;

  setUp(() {
    repo = _MockRepo();
    shelter = _MockShelter();
    loader = _MockLoader();
    when(() => shelter.shelterId).thenReturn(50);
    when(
      () => repo.getById(any(), shelterId: any(named: 'shelterId')),
    ).thenAnswer((_) async => Ok(_animalWithImages()));
  });

  test('init loads existing images as chosen gallery items', () async {
    final cubit = PhotoGalleryCubit(repo, shelter, loader, animalId: 501);
    await Future<void>.delayed(Duration.zero);

    final items = cubit.state.data.valueOrNull!;
    // 2 network images (chosen) + preset avatars (not chosen).
    final network = items.where((e) => e.network != null).toList();
    expect(network, hasLength(2));
    expect(network.every((e) => e.isChoosed), isTrue);
    expect(cubit.choosedCount, 2);
    await cubit.close();
  });

  test('submit retains chosen network image ids and adds no new images', () async {
    when(
      () => repo.updatePhotos(
        any(),
        newImages: any(named: 'newImages'),
        retainImageIds: any(named: 'retainImageIds'),
        shelterId: any(named: 'shelterId'),
      ),
    ).thenAnswer((_) async => Ok(_animalWithImages()));

    final cubit = PhotoGalleryCubit(repo, shelter, loader, animalId: 501);
    await Future<void>.delayed(Duration.zero);

    final ok = await cubit.submit();

    expect(ok, isTrue);
    final captured = verify(
      () => repo.updatePhotos(
        501,
        newImages: captureAny(named: 'newImages'),
        retainImageIds: captureAny(named: 'retainImageIds'),
        shelterId: 50,
      ),
    ).captured;
    final newImages = captured[0] as List<AnimalImageInput>;
    final retainIds = captured[1] as List<int>;
    expect(newImages, isEmpty);
    expect(retainIds, [9001, 9002]);
    await cubit.close();
  });

  test('submit surfaces repository failure as error state', () async {
    when(
      () => repo.updatePhotos(
        any(),
        newImages: any(named: 'newImages'),
        retainImageIds: any(named: 'retainImageIds'),
        shelterId: any(named: 'shelterId'),
      ),
    ).thenAnswer((_) async => const Err(NoInternet()));

    final cubit = PhotoGalleryCubit(repo, shelter, loader, animalId: 501);
    await Future<void>.delayed(Duration.zero);

    final ok = await cubit.submit();

    expect(ok, isFalse);
    expect(cubit.state.data.hasError, isTrue);
    await cubit.close();
  });

  group('editPhoto of an uploaded image', () {
    Animal animalWithLarge() => const Animal(
      id: 501,
      name: 'Барсик',
      shelterId: 50,
      status: AnimalStatus.inTheShelter,
      images: [AnimalImage(id: 9001, small: 's1', large: 'https://cdn.example/large-1.jpg', filename: 'one.jpg')],
      attributes: {},
    );

    setUp(() {
      when(
        () => repo.getById(any(), shelterId: any(named: 'shelterId')),
      ).thenAnswer((_) async => Ok(animalWithLarge()));
    });

    test('downloads the original through the loader and replaces the item', () async {
      final original = Uint8List.fromList([1, 2, 3]);
      final edited = Uint8List.fromList([9, 9]);
      when(() => loader.load('https://cdn.example/large-1.jpg')).thenAnswer((_) async => original);

      final cubit = PhotoGalleryCubit(repo, shelter, loader, animalId: 501);
      await Future<void>.delayed(Duration.zero);
      final item = cubit.state.data.valueOrNull!.firstWhere((e) => e.network?.id == 9001);

      Uint8List? passedToEditor;
      await cubit.editPhoto(
        item,
        edit: (bytes) async {
          passedToEditor = bytes;
          return edited;
        },
      );

      expect(passedToEditor, original);
      final replaced = cubit.state.data.valueOrNull!.firstWhere((e) => e.filePath == 'one.jpg');
      expect(replaced.bytes, edited);
      expect(replaced.network, isNull, reason: 'an edited upload is sent as a new image');
      expect(replaced.isChoosed, isTrue);
      await cubit.close();
    });

    test('leaves the list alone when the original cannot be downloaded', () async {
      when(() => loader.load(any())).thenAnswer((_) async => null);

      final cubit = PhotoGalleryCubit(repo, shelter, loader, animalId: 501);
      await Future<void>.delayed(Duration.zero);
      final before = cubit.state.data.valueOrNull!;
      final item = before.firstWhere((e) => e.network?.id == 9001);

      var editorOpened = false;
      await cubit.editPhoto(
        item,
        edit: (bytes) async {
          editorOpened = true;
          return bytes;
        },
      );

      expect(editorOpened, isFalse);
      expect(cubit.state.data.valueOrNull, before);
      await cubit.close();
    });
  });
}
