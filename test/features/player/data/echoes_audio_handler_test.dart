import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:echoes/features/player/data/echoes_audio_handler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

/// Imita o just_audio: o `Future` de `play()` só termina quando a
/// reprodução para.
class _PlayingForeverPlayer extends Fake implements AudioPlayer {
  int playCalls = 0;
  final calls = <String>[];

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> setSpeed(double speed) async => calls.add('speed $speed');

  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> children, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    calls.add('sources ${children.length}');
    return null;
  }

  @override
  int? get currentIndex => 0;
  @override
  Duration? get duration => null;

  @override
  Future<void> play() {
    playCalls++;
    return Completer<void>().future;
  }

  @override
  Stream<PlaybackEvent> get playbackEventStream => const Stream.empty();
  @override
  Stream<bool> get playingStream => const Stream.empty();
  @override
  Stream<int?> get currentIndexStream => const Stream.empty();
  @override
  Stream<Duration?> get durationStream => const Stream.empty();
  @override
  Stream<ProcessingState> get processingStateStream => const Stream.empty();
  @override
  Stream<double> get speedStream => const Stream.empty();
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
  test('play() retorna sem esperar a reprodução terminar', () async {
    final player = _PlayingForeverPlayer();
    final handler = EchoesAudioHandler(player, _labels);

    await handler.play().timeout(const Duration(seconds: 1));

    expect(player.playCalls, 1);
  });

  test('load() aplica a velocidade do livro antes de carregar', () async {
    final player = _PlayingForeverPlayer();
    final handler = EchoesAudioHandler(player, _labels);

    await handler.load(
      [const MediaItem(id: 'content://a', title: 'a')],
      index: 0,
      position: Duration.zero,
      speed: 1.25,
    );

    expect(player.calls, ['pause', 'speed 1.25', 'sources 1']);
  });

  test('setSpeed() repassa ao player', () async {
    final player = _PlayingForeverPlayer();
    final handler = EchoesAudioHandler(player, _labels);

    await handler.setSpeed(2);

    expect(player.calls, ['speed 2.0']);
  });
}
