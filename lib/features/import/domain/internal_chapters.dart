/// Capítulo marcado dentro de um arquivo, como vem dos metadados.
typedef ChapterMark = ({String title, Duration start, Duration? end});

/// Trecho de um arquivo que vira um capítulo do livro.
typedef ChapterSpan = ({String title, Duration start, Duration end});

/// Regras dos capítulos internos (ex.: M4B) — docs/FEATURES.md §1.3.
abstract final class InternalChapters {
  /// Menor capítulo aceito: abaixo disso a lista é considerada inválida.
  static const minLength = Duration(seconds: 1);

  /// Converte as marcas de um arquivo em trechos contíguos que cobrem o
  /// arquivo inteiro, ou devolve nulo se o arquivo deve continuar sendo um
  /// único capítulo.
  ///
  /// Exige ao menos 2 marcas com inícios crescentes, todas antes do fim e
  /// com pelo menos [minLength] cada. O fim de cada trecho é o início do
  /// seguinte; o primeiro começa em zero (nada do áudio fica de fora) e o
  /// último termina em [fileDuration] ou, sem ela, no fim marcado.
  static List<ChapterSpan>? spans(
    List<ChapterMark> marks,
    Duration? fileDuration,
  ) {
    if (marks.length < 2) return null;
    final total = fileDuration ?? marks.last.end;
    if (total == null) return null;

    final spans = <ChapterSpan>[];
    for (var i = 0; i < marks.length; i++) {
      final start = i == 0 ? Duration.zero : marks[i].start;
      final end = i + 1 < marks.length ? marks[i + 1].start : total;
      if (end - start < minLength) return null;
      spans.add((title: marks[i].title, start: start, end: end));
    }
    return spans;
  }

  /// Onde fica, nos [chapters] novos, a [position] de um capítulo antigo do
  /// arquivo [uri] que começava em [oldStart] (nulo = início do arquivo).
  ///
  /// Procura o capítulo novo do mesmo arquivo que contém o instante absoluto
  /// e devolve o id dele e a posição relativa a ele. Nulo se o arquivo não
  /// está mais no livro.
  static ({String chapterId, Duration position})? relocate({
    required String uri,
    required Duration? oldStart,
    required Duration position,
    required List<({String id, String uri, Duration? start, Duration? end})>
    chapters,
  }) {
    final absolute = (oldStart ?? Duration.zero) + position;
    final sameFile = [
      for (final c in chapters)
        if (c.uri == uri) c,
    ];
    if (sameFile.isEmpty) return null;
    for (final c in sameFile) {
      final start = c.start ?? Duration.zero;
      final end = c.end;
      if (absolute >= start && (end == null || absolute < end)) {
        return (chapterId: c.id, position: absolute - start);
      }
    }
    // Depois do fim do último trecho: fica no fim dele.
    final last = sameFile.last;
    final start = last.start ?? Duration.zero;
    final end = last.end;
    return (
      chapterId: last.id,
      position: end == null ? absolute - start : end - start,
    );
  }
}
