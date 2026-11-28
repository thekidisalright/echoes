/// Capítulo de um livro: um arquivo de áudio ou, em arquivos com capítulos
/// internos, um trecho dele (id `<uri>#<índice>`).
class Chapter {
  const Chapter({
    required this.id,
    required this.bookId,
    required this.title,
    required this.uri,
    required this.sortOrder,
    this.trackNumber,
    this.duration,
    this.start,
    this.end,
  });

  final String id;
  final String bookId;
  final String title;
  final String uri;
  final int sortOrder;
  final int? trackNumber;
  final Duration? duration;

  /// Trecho do arquivo em capítulos internos (ex.: M4B); nulos quando o
  /// capítulo é o arquivo inteiro.
  final Duration? start;
  final Duration? end;
}
