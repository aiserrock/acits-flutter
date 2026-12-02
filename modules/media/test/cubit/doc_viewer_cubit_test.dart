import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:media/media.dart';
import 'package:mocktail/mocktail.dart';
import 'package:util/util.dart';

class MockPdfjsReady extends Mock implements PdfjsReadyPort {}

void main() {
  final pdf = Uint8List.fromList([37, 80, 68, 70]); // %PDF
  late MockPdfjsReady pdfjs;

  setUp(() {
    pdfjs = MockPdfjsReady();
    when(() => pdfjs.ensure()).thenAnswer((_) async {});
  });

  test('loads on creation and shows the bytes once pdf.js is ready', () async {
    final cubit = DocViewerCubit(() async => pdf, pdfjs);
    expect(cubit.state, isA<DataLoading<Uint8List>>());

    await cubit.stream.firstWhere((state) => state is! DataLoading<Uint8List>);

    expect(cubit.state.valueOrNull, pdf);
    verify(() => pdfjs.ensure()).called(1);
    await cubit.close();
  });

  test('a failing fetch surfaces its Failure and does not wait for pdf.js', () async {
    final cubit = DocViewerCubit(() async => throw const NoInternet(), pdfjs);

    await cubit.stream.firstWhere((state) => state is! DataLoading<Uint8List>);

    expect((cubit.state as DataError<Uint8List>).error, isA<NoInternet>());
    verifyNever(() => pdfjs.ensure());
    await cubit.close();
  });

  test('an unexpected error becomes UnknownFailure', () async {
    final cubit = DocViewerCubit(() async => throw StateError('boom'), pdfjs);

    await cubit.stream.firstWhere((state) => state is! DataLoading<Uint8List>);

    expect((cubit.state as DataError<Uint8List>).error, isA<UnknownFailure>());
    await cubit.close();
  });

  test('pdf.js that never loads is reported as an error', () async {
    when(() => pdfjs.ensure()).thenThrow(StateError('pdf.js missing'));
    final cubit = DocViewerCubit(() async => pdf, pdfjs);

    await cubit.stream.firstWhere((state) => state is! DataLoading<Uint8List>);

    expect(cubit.state, isA<DataError<Uint8List>>());
    await cubit.close();
  });

  test('fetchData retries after an error', () async {
    var calls = 0;
    final cubit = DocViewerCubit(() async {
      calls++;
      if (calls == 1) throw const NoInternet();
      return pdf;
    }, pdfjs);
    await cubit.stream.firstWhere((state) => state is DataError<Uint8List>);

    await cubit.fetchData();

    expect(cubit.state.valueOrNull, pdf);
    expect(calls, 2);
    await cubit.close();
  });
}
