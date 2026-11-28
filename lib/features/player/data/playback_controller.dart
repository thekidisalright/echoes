import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'package:rxdart/rxdart.dart';

import '../../import/domain/internal_chapters.dart';
import '../../library/data/library_repository.dart';
import '../../library/domain/book.dart';
import '../../library/domain/chapter.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/playback_speed.dart';
import '../domain/player_state.dart';
import 'echoes_audio_handler.dart';
import 'progress_repository.dart';
import 'progress_saver.dart';

/// API do player para a UI: abrir livro, tocar, pausar, pular.
///
/// Publica [state] (livro, capítulo, tocando…) e [position] separados.
class PlaybackController {
  PlaybackController({
    required this._handler,
    required this._library,
    required this._progress,
    required this._settings,
    required this._saver,
  }) {
    _state = Rx.combineLatest6(
      _book,
      _handler.currentIndexStream,
      _handler.playingStream,
      _handler.processingStateStream,
      _handler.durationStream,
      _handler.speedStream,
      _buildState,
    ).where((_) => !_loading).shareValueSeeded(PlayerState.empty);

    _snapshots =
        Rx.combineLatest4(
              _book,
              _handler.currentIndexStream,
              _handler.playingStream,
              _handler.positionStream,
              _buildSnapshot,
            )
            .where((s) => s != null && !_loading && !_rescanning)
            .cast<PlaybackSnapshot>()
            .listen(_saver.onSnapshot);
    _handler.onBeforeStop = _saver.flush;
    _completion = _state.listen(_onState);
  }

  final EchoesAudioHandler _handler;
  final LibraryRepository _library;
  final ProgressRepository _progress;
  final SettingsRepository _settings;
  final ProgressSaver _saver;

  final _book = BehaviorSubject<_LoadedBook?>.seeded(null);
  late final ValueStream<PlayerState> _state;
  late final StreamSubscription<PlaybackSnapshot> _snapshots;
  late final StreamSubscription<PlayerState> _completion;

  /// Estado anterior, para perceber o fim do livro enquanto tocava.
  PlayerState _previous = PlayerState.empty;

  /// Verdadeiro enquanto um livro novo carrega: os eventos do player ainda
  /// misturam o livro anterior com o novo e não podem ser salvos.
  bool _loading = false;

  /// Verdadeiro enquanto a origem do livro carregado é reescaneada: os
  /// capítulos podem mudar de id no meio e o progresso não pode ser gravado
  /// com um capítulo que deixou de existir.
  bool _rescanning = false;

  Stream<PlayerState> get state => _state;
  PlayerState get currentState => _state.value;
  Stream<Duration> get position => _handler.positionStream;

  String? get currentBookId => _book.value?.book.id;

  /// Posição atual dentro do capítulo (para criar marcadores).
  Duration get currentPosition => _handler.position;

  /// Abre o livro no capítulo e na posição salvos. Se já é o livro atual,
  /// só toca (com [autoplay]). Devolve falso se o livro não existe mais.
  Future<bool> openBook(String bookId, {bool autoplay = false}) async {
    if (currentBookId == bookId) {
      if (autoplay) await play();
      return true;
    }
    final book = await _library.getBook(bookId);
    final chapters = await _library.chaptersOf(bookId);
    if (book == null || chapters.isEmpty) return false;

    final saved = await _progress.getProgress(bookId);
    final savedIndex = saved == null
        ? -1
        : chapters.indexWhere((c) => c.id == saved.chapterId);
    final index = savedIndex < 0 ? 0 : savedIndex;
    final position = savedIndex < 0 ? Duration.zero : saved!.position;

    _loading = true;
    try {
      await _saver.flush();
      _saver.reset();
      await _handler.load(
        [for (final c in chapters) _mediaItem(book, c)],
        index: index,
        position: position,
        speed: PlaybackSpeed.clamp(book.playbackSpeed),
      );
      _loading = false;
      _book.add(_LoadedBook(book, chapters));
    } catch (_) {
      _loading = false;
      _book.add(null);
      await _handler.unload();
      rethrow;
    }

    await _settings.setLastPlayedBookId(bookId);
    if (autoplay) {
      await _progress.touchLastPlayed(bookId);
      await play();
    }
    return true;
  }

  /// Reabre o último livro tocado, sem tocar (início do app).
  Future<void> restoreLastBook() async {
    final id = await _settings.getLastPlayedBookId();
    if (id == null || currentBookId != null) return;
    if (!await openBook(id)) await _settings.setLastPlayedBookId(null);
  }

  /// Relê título, autor e capa do livro carregado, se for [bookId] (o
  /// usuário editou o livro). Não interrompe a reprodução.
  Future<void> refreshBook(String bookId) async {
    final loaded = _book.value;
    if (loaded == null || loaded.book.id != bookId) return;
    final book = await _library.getBook(bookId);
    if (book == null || _book.value?.book.id != bookId) return;
    _book.add(_LoadedBook(book, loaded.chapters));
    _handler.updateItems([
      for (final c in loaded.chapters) _mediaItem(book, c),
    ]);
  }

  /// Antes de reescanear a origem [sourceId]: se o livro carregado é dela,
  /// grava o progresso e suspende as gravações até [endRescan]. A
  /// reprodução continua.
  Future<void> beginRescan(String sourceId) async {
    if (_book.value?.book.sourceId != sourceId) return;
    await _saver.flush();
    _rescanning = true;
  }

  /// Depois do reescaneamento. Se os capítulos do livro carregado mudaram
  /// (ex.: o M4B ganhou capítulos internos), leva a posição atual ao
  /// capítulo equivalente ([InternalChapters.relocate]), grava e recarrega,
  /// tocando se estava tocando. Se o livro sumiu, descarrega sem gravar.
  Future<void> endRescan() async {
    if (!_rescanning) return;
    try {
      await _reloadAfterRescan();
    } finally {
      _rescanning = false;
    }
  }

  Future<void> _reloadAfterRescan() async {
    final loaded = _book.value;
    if (loaded == null) return;
    final bookId = loaded.book.id;
    final book = await _library.getBook(bookId);
    final chapters = await _library.chaptersOf(bookId);
    if (book == null || chapters.isEmpty) {
      _saver.reset();
      _book.add(null);
      await _handler.unload();
      return;
    }

    final items = [for (final c in chapters) _mediaItem(book, c)];
    final sameChapters =
        chapters.length == loaded.chapters.length &&
        [
          for (var i = 0; i < chapters.length; i++)
            chapters[i].id == loaded.chapters[i].id,
        ].every((same) => same);
    if (sameChapters) {
      _book.add(_LoadedBook(book, chapters));
      _handler.updateItems(items);
      return;
    }

    final playing = _handler.playing;
    final current = loaded
        .chapters[_handler.currentIndex.clamp(0, loaded.chapters.length - 1)];
    final to = InternalChapters.relocate(
      uri: current.uri,
      oldStart: current.start,
      position: _handler.position,
      chapters: [
        for (final c in chapters)
          (id: c.id, uri: c.uri, start: c.start, end: c.end),
      ],
    );
    final found = to == null
        ? -1
        : chapters.indexWhere((c) => c.id == to.chapterId);
    final index = found < 0 ? 0 : found;
    final position = found < 0 ? Duration.zero : to!.position;
    await _progress.saveProgress(bookId, chapters[index].id, position);

    _loading = true;
    try {
      _saver.reset();
      await _handler.load(
        items,
        index: index,
        position: position,
        speed: PlaybackSpeed.clamp(book.playbackSpeed),
      );
      _loading = false;
      _book.add(_LoadedBook(book, chapters));
    } catch (_) {
      _loading = false;
      _book.add(null);
      await _handler.unload();
      rethrow;
    }
    if (playing) await play();
  }

  /// Salva e descarrega o livro atual (ex.: a origem dele foi removida).
  Future<void> close() async {
    await _saver.flush();
    _saver.reset();
    _book.add(null);
    await _handler.unload();
  }

  /// Toca. Um livro concluído parado no fim recomeça do primeiro capítulo
  /// e deixa de estar concluído.
  Future<void> play() async {
    final bookId = currentBookId;
    if (bookId == null) return;
    if (_atEnd() && ((await _library.getBook(bookId))?.completed ?? false)) {
      await _library.setCompleted(bookId, completed: false);
      await _handler.skipToQueueItem(0);
    }
    await _handler.play();
  }

  /// No fim do último capítulo (terminou ou a menos de 1 s do fim).
  bool _atEnd() {
    final state = _state.value;
    if (!state.hasBook || !state.isLastChapter) return false;
    if (state.completed) return true;
    final duration = state.duration;
    return duration != null &&
        _handler.position >= duration - const Duration(seconds: 1);
  }

  /// Marca o livro como concluído quando o último capítulo termina
  /// enquanto tocava. Abrir um livro já parado no fim não marca de novo.
  void _onState(PlayerState state) {
    final previous = _previous;
    _previous = state;
    final book = state.book;
    if (book == null || previous.book?.id != book.id) return;
    if (state.completed && !previous.completed && previous.playing) {
      unawaited(_library.setCompleted(book.id, completed: true));
    }
  }

  Future<void> pause() => _handler.pause();

  Future<void> togglePlay() => _handler.playing ? pause() : play();

  Future<void> seek(Duration position) => _handler.seek(position);

  /// Muda a velocidade do livro atual e a grava para as próximas aberturas.
  Future<void> setSpeed(double speed) async {
    final bookId = currentBookId;
    if (bookId == null) return;
    final value = PlaybackSpeed.clamp(speed);
    await _handler.setSpeed(value);
    await _library.setPlaybackSpeed(bookId, value);
  }

  Future<void> rewind() => _handler.rewind();

  Future<void> fastForward() => _handler.fastForward();

  Future<void> nextChapter() => _handler.skipToNext();

  Future<void> previousChapter() => _handler.skipToPrevious();

  /// Vai para o início do capítulo [index] e toca.
  Future<void> playChapter(int index) async {
    await _handler.skipToQueueItem(index);
    await play();
  }

  /// Vai ao capítulo [chapterId] na [position] e toca (marcadores).
  /// Devolve falso se o capítulo não está no livro carregado.
  Future<bool> playAt(String chapterId, Duration position) async {
    final chapters = _book.value?.chapters ?? const <Chapter>[];
    final index = chapters.indexWhere((c) => c.id == chapterId);
    if (index < 0) return false;
    await _handler.seekInChapter(index, position);
    await play();
    return true;
  }

  /// Salva agora (app indo para segundo plano).
  Future<void> saveNow() => _saver.flush();

  Future<void> dispose() async {
    await _completion.cancel();
    await _snapshots.cancel();
    await _book.close();
  }

  static MediaItem _mediaItem(Book book, Chapter chapter) => MediaItem(
    // Id do capítulo: capítulos internos de um M4B dividem o mesmo URI.
    id: chapter.id,
    extras: {
      EchoesAudioHandler.uriKey: chapter.uri,
      if (chapter.start != null && chapter.end != null) ...{
        EchoesAudioHandler.startKey: chapter.start!.inMilliseconds,
        EchoesAudioHandler.endKey: chapter.end!.inMilliseconds,
      },
    },
    title: chapter.title,
    artist: book.author.isEmpty ? null : book.author,
    album: book.title,
    duration: chapter.duration,
    artUri: book.coverPath == null ? null : Uri.file(book.coverPath!),
  );

  static PlayerState _buildState(
    _LoadedBook? loaded,
    int? index,
    bool playing,
    ProcessingState processing,
    Duration? duration,
    double speed,
  ) {
    if (loaded == null) return PlayerState.empty;
    final i = (index ?? 0).clamp(0, loaded.chapters.length - 1);
    return PlayerState(
      book: loaded.book,
      chapters: loaded.chapters,
      chapterIndex: i,
      duration: duration ?? loaded.chapters[i].duration,
      playing: playing && processing != ProcessingState.completed,
      buffering:
          processing == ProcessingState.loading ||
          processing == ProcessingState.buffering,
      completed: processing == ProcessingState.completed,
      speed: speed,
    );
  }

  static PlaybackSnapshot? _buildSnapshot(
    _LoadedBook? loaded,
    int? index,
    bool playing,
    Duration position,
  ) {
    if (loaded == null || index == null) return null;
    if (index < 0 || index >= loaded.chapters.length) return null;
    return PlaybackSnapshot(
      bookId: loaded.book.id,
      chapterId: loaded.chapters[index].id,
      position: position,
      playing: playing,
    );
  }
}

class _LoadedBook {
  const _LoadedBook(this.book, this.chapters);

  final Book book;
  final List<Chapter> chapters;
}
