import 'package:echoes/features/import/domain/internal_chapters.dart';
import 'package:flutter_test/flutter_test.dart';

Duration s(int seconds) => Duration(seconds: seconds);

ChapterMark mark(String title, int start, [int? end]) =>
    (title: title, start: s(start), end: end == null ? null : s(end));

void main() {
  group('spans', () {
    test('trechos contíguos até a duração do arquivo', () {
      final spans = InternalChapters.spans([
        mark('A', 0, 50),
        mark('B', 60, 90),
        mark('C', 100),
      ], s(120))!;
      expect([for (final x in spans) x.title], ['A', 'B', 'C']);
      // O fim de cada um é o início do seguinte (sem buracos).
      expect([for (final x in spans) x.start], [s(0), s(60), s(100)]);
      expect([for (final x in spans) x.end], [s(60), s(100), s(120)]);
    });

    test('o primeiro começa em zero mesmo se a marca começa depois', () {
      final spans = InternalChapters.spans([
        mark('A', 5),
        mark('B', 60),
      ], s(120))!;
      expect(spans.first.start, Duration.zero);
    });

    test('sem duração do arquivo usa o fim marcado do último', () {
      final spans = InternalChapters.spans([
        mark('A', 0),
        mark('B', 60, 90),
      ], null)!;
      expect(spans.last.end, s(90));
    });

    test('menos de duas marcas: o arquivo continua inteiro', () {
      expect(InternalChapters.spans([], s(10)), isNull);
      expect(InternalChapters.spans([mark('A', 0)], s(10)), isNull);
    });

    test('sem duração e sem fim marcado: inválido', () {
      expect(
        InternalChapters.spans([mark('A', 0), mark('B', 60)], null),
        isNull,
      );
    });

    test('capítulo curto demais invalida a lista (tempos suspeitos)', () {
      // Caso real: escala errada empurra o último para o fim do arquivo.
      final marks = [
        mark('A', 0),
        (title: 'B', start: const Duration(milliseconds: 119995), end: null),
      ];
      expect(InternalChapters.spans(marks, s(120)), isNull);
    });

    test('inícios fora de ordem ou além do fim: inválido', () {
      expect(
        InternalChapters.spans([mark('A', 0), mark('B', 0)], s(10)),
        isNull,
      );
      expect(
        InternalChapters.spans([mark('A', 0), mark('B', 30)], s(20)),
        isNull,
      );
    });
  });

  group('relocate', () {
    const uri = 'content://livro.m4b';
    final internal = [
      (id: '$uri#0', uri: uri, start: s(0), end: s(60)),
      (id: '$uri#1', uri: uri, start: s(60), end: s(100)),
      (id: '$uri#2', uri: uri, start: s(100), end: s(120)),
    ];

    test('arquivo inteiro → capítulo interno que contém a posição', () {
      final to = InternalChapters.relocate(
        uri: uri,
        oldStart: null,
        position: s(75),
        chapters: internal,
      );
      expect(to, (chapterId: '$uri#1', position: s(15)));
    });

    test('início de um capítulo cai nele, não no anterior', () {
      final to = InternalChapters.relocate(
        uri: uri,
        oldStart: null,
        position: s(60),
        chapters: internal,
      );
      expect(to?.chapterId, '$uri#1');
    });

    test('capítulo interno → arquivo inteiro', () {
      final to = InternalChapters.relocate(
        uri: uri,
        oldStart: s(100),
        position: s(5),
        chapters: [(id: uri, uri: uri, start: null, end: null)],
      );
      expect(to, (chapterId: uri, position: s(105)));
    });

    test('além do último trecho fica no fim dele', () {
      final to = InternalChapters.relocate(
        uri: uri,
        oldStart: null,
        position: s(500),
        chapters: internal,
      );
      expect(to, (chapterId: '$uri#2', position: s(20)));
    });

    test('arquivo que saiu do livro: nulo', () {
      expect(
        InternalChapters.relocate(
          uri: 'content://outro.mp3',
          oldStart: null,
          position: s(1),
          chapters: internal,
        ),
        isNull,
      );
    });
  });
}
