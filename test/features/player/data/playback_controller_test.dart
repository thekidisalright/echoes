import 'dart:async';

import 'package:echoes/core/database/app_database.dart';
import 'package:echoes/features/bookmarks/data/bookmark_repository.dart';
import 'package:echoes/features/library/data/library_repository.dart';
import 'package:echoes/features/player/data/echoes_audio_handler.dart';
import 'package:echoes/features/player/data/playback_controller.dart';
import 'package:echoes/features/player/data/progress_repository.dart';
import 'package:echoes/features/player/data/progress_saver.dart';
import 'package:echoes/features/player/domain/player_state.dart';
import 'package:echoes/features/settings/data/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' hide PlayerState;
import 'package:rxdart/rxdart.dart';

import '../../../fakes/test_database.dart';

/// Player falso: guarda a fila, o índice e a posição, e publica os streams
/// que o handler e o controller observam.
class _FakePlayer extends Fake implements AudioPlayer {
  final index = BehaviorSubject<int?>.seeded(null);
  final playingSubject = BehaviorSubject<bool>.seeded(false);
  final positionSubject = BehaviorSubject<Duration>.seeded(Duration.zero);
  final speedSubject = BehaviorSubject<double>.seeded(1);
  final processing = BehaviorSubject<ProcessingState>.seeded(
    ProcessingState.idle,
  );
  List<AudioSource> sources = const [];

  /// Avança a reprodução (o áudio continua tocando durante a importação).
  void moveTo(Duration position) => positionSubject.add(position);

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> children, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    sources = children;
    index.add(initialIndex ?? 0);
    positionSubject.add(initialPosition ?? Duration.zero);
    processing.add(ProcessingState.ready);
    return null;
  }

  @override
  Future<void> play() async => playingSubject.add(true);
  @override
  Future<void> pause() async => playingSubject.add(false);
  @override
  Future<void> stop() async {
    playingSubject.add(false);
    processing.add(ProcessingState.idle);
  }

  @override
  Future<void> setSpeed(double speed) async => speedSubject.add(speed);
  @override
  Future<void> seek(Duration? position, {int? index}) async {
    if (index != null) this.index.add(index);
    positionSubject.add(position ?? Duration.zero);
  }

  @override
  Stream<PlaybackEvent> get playbackEventStream => const Stream.empty();
  @override
  Stream<bool> get playingStream => playingSubject;
  @override
  Stream<int?> get currentIndexStream => index;
  @override
  Stream<Duration?> get durationStream => Stream.value(null);
  @override
  Stream<ProcessingState> get processingStateStream => processing;
  @override
  Stream<double> get speedStream => speedSubject;
  @override
  Stream<Duration> get positionStream => positionSubject;

  @override
  Duration get position => positionSubject.value;
  @override
  int? get currentIndex => index.value;
  @override
  bool get playing => playingSubject.value;
  @override
  Duration? get duration => null;
  @override
  double get speed => speedSubject.value;
  @override
  ProcessingState get processingState => processing.value;
  @override
  Duration get bufferedPosition => Duration.zero;
}

const _labels = NotificationLabels(
  previous: 'p',
  rewind: 'r',
  play: 'pl',
  pause: 'pa',
  forward: 'f',
  next: 'n',
);

void main() {
  const m4b = 'f:fogo.m4b';
  late AppDatabase db;
  late LibraryRepository library;
  late ProgressRepository progress;
  late BookmarkRepository bookmarks;
  late _FakePlayer player;
  late PlaybackController controller;

  setUp(() async {
    db = memoryDatabase();
    library = LibraryRepository(db);
    progress = ProgressRepository(db);
    bookmarks = BookmarkRepository(db);
    player = _FakePlayer();
    controller = PlaybackController(
      handler: EchoesAudioHandler(player, _labels),
      library: library,
      progress: progress,
      settings: SettingsRepository(db),
      saver: ProgressSaver(progress),
    );

    // Fogo como arquivo único, e outro livro.
    await library.saveScannedSource(
      folder('tree:a', [
        book('dir:fogo', [chapter(m4b)]),
        book('dir:outro', [chapter('f:outro.mp3')]),
      ]),
    );
    await progress.saveProgress('dir:fogo', m4b, const Duration(seconds: 70));
    // Na app a UI observa o estado; sem ouvinte, currentState não anda.
    addTearDown(controller.state.listen((_) {}).cancel);
    expect(await controller.openBook('dir:fogo', autoplay: true), isTrue);
  });

  Future<PlayerState> current() async {
    await pumpEventQueue();
    return controller.currentState;
  }

  tearDown(() async {
    await controller.dispose();
    await db.close();
  });

  Future<void> rescanWithParts() => library.saveScannedSource(
    folder('tree:a', [
      book('dir:fogo', [part(m4b, 0, 0, 60), part(m4b, 1, 60, 100)]),
      book('dir:outro', [chapter('f:outro.mp3')]),
    ]),
  );

  test('M4B ganha capítulos com o livro tocando: a posição é mantida e '
      'sobrevive à troca de livro', () async {
    await controller.beginRescan('tree:a');
    player.moveTo(const Duration(seconds: 75)); // tocou durante a importação
    await rescanWithParts();
    await controller.endRescan();

    expect((await current()).chapters.map((c) => c.id), ['$m4b#0', '$m4b#1']);
    expect((await current()).chapterIndex, 1);
    expect(player.position, const Duration(seconds: 15));
    expect(player.playing, isTrue);
    expect(player.sources, hasLength(2));
    expect(player.sources, everyElement(isA<ClippingAudioSource>()));

    // Trocar de livro grava o capítulo novo, não o antigo.
    await controller.openBook('dir:outro');
    final saved = (await progress.getProgress('dir:fogo'))!;
    expect(saved.chapterId, '$m4b#1');
    expect(saved.position, const Duration(seconds: 15));

    await controller.openBook('dir:fogo');
    expect((await current()).chapterIndex, 1);
    expect(player.position, const Duration(seconds: 15));
  });

  test('sem gravações com o capítulo antigo durante a importação', () async {
    await controller.beginRescan('tree:a');
    await rescanWithParts();
    // O player ainda mostra o capítulo antigo e anda 20 s: nada é gravado.
    player.moveTo(const Duration(seconds: 90));
    await pumpEventQueue();
    expect((await progress.getProgress('dir:fogo'))!.chapterId, '$m4b#1');

    await controller.endRescan();
    final saved = (await progress.getProgress('dir:fogo'))!;
    expect(saved.chapterId, '$m4b#1');
    expect(saved.position, const Duration(seconds: 30));
  });

  test('origem de outro livro não interrompe o player', () async {
    await controller.beginRescan('tree:outra');
    await controller.endRescan();
    expect((await current()).chapters.single.id, m4b);
  });

  test('capítulos iguais só atualizam o livro, sem recarregar', () async {
    final before = player.sources;
    await controller.beginRescan('tree:a');
    await library.saveScannedSource(
      folder('tree:a', [
        book('dir:fogo', [chapter(m4b)], title: 'Fogo e Sangue'),
        book('dir:outro', [chapter('f:outro.mp3')]),
      ]),
    );
    await controller.endRescan();
    expect(identical(player.sources, before), isTrue);
    expect((await current()).book?.title, 'Fogo e Sangue');
  });

  group('concluído', () {
    test('fim do último capítulo tocando marca o livro', () async {
      player.processing.add(ProcessingState.completed);
      await pumpEventQueue();
      expect((await library.getBook('dir:fogo'))!.completed, isTrue);
    });

    test('fim sem estar tocando não marca', () async {
      await player.pause();
      await pumpEventQueue();
      player.processing.add(ProcessingState.completed);
      await pumpEventQueue();
      expect((await library.getBook('dir:fogo'))!.completed, isFalse);
    });

    test('tocar um livro concluído parado no fim recomeça do início e '
        'desmarca', () async {
      player.processing.add(ProcessingState.completed);
      await pumpEventQueue();
      await player.pause();
      expect((await library.getBook('dir:fogo'))!.completed, isTrue);

      await controller.play();
      await pumpEventQueue();
      expect(player.currentIndex, 0);
      expect(player.position, Duration.zero);
      expect(player.playing, isTrue);
      expect((await library.getBook('dir:fogo'))!.completed, isFalse);
    });

    test(
      'marcado à mão no meio do livro: tocar continua de onde está',
      () async {
        await player.pause();
        await library.setCompleted('dir:fogo', completed: true);
        await controller.play();
        await pumpEventQueue();
        expect(player.position, const Duration(seconds: 70));
        expect((await library.getBook('dir:fogo'))!.completed, isTrue);
      },
    );
  });

  test('livro removido na importação é descarregado', () async {
    await bookmarks.add('dir:fogo', m4b, Duration.zero);
    await controller.beginRescan('tree:a');
    await library.saveScannedSource(
      folder('tree:a', [
        book('dir:outro', [chapter('f:outro.mp3')]),
      ]),
    );
    await controller.endRescan();
    expect(controller.currentBookId, isNull);
  });
}
