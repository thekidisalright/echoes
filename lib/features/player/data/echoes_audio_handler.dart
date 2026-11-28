import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../domain/skip_rules.dart';

/// Rótulos das ações da notificação (acessibilidade). Vêm de fora para o
/// handler não depender dos textos de UI.
class NotificationLabels {
  const NotificationLabels({
    required this.previous,
    required this.rewind,
    required this.play,
    required this.pause,
    required this.forward,
    required this.next,
  });

  final String previous;
  final String rewind;
  final String play;
  final String pause;
  final String forward;
  final String next;
}

/// Ponte entre o just_audio e o audio_service: fila de capítulos,
/// notificação, tela de bloqueio e botões de mídia.
class EchoesAudioHandler extends BaseAudioHandler with SeekHandler {
  EchoesAudioHandler(this._player, this._labels) {
    _subscriptions
      ..add(_player.playbackEventStream.listen(_publishState))
      ..add(_player.playingStream.listen((_) => _publishState()))
      ..add(_player.speedStream.listen((_) => _publishState()))
      ..add(_player.currentIndexStream.listen(_publishMediaItem))
      ..add(_player.durationStream.listen(_publishDuration))
      ..add(_player.processingStateStream.listen(_onProcessingState));
  }

  final AudioPlayer _player;
  final NotificationLabels _labels;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  /// Chamado antes de parar o serviço (para salvar o progresso).
  Future<void> Function()? onBeforeStop;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<int?> get currentIndexStream => _player.currentIndexStream;
  Stream<bool> get playingStream => _player.playingStream;
  Stream<ProcessingState> get processingStateStream =>
      _player.processingStateStream;
  Stream<double> get speedStream => _player.speedStream;

  Duration get position => _player.position;
  int get currentIndex => _player.currentIndex ?? 0;
  bool get playing => _player.playing;

  /// Carrega os capítulos já no [index] e na [position] iniciais, na
  /// [speed] do livro, sem tocar.
  Future<void> load(
    List<MediaItem> items, {
    required int index,
    required Duration position,
    double speed = 1,
  }) async {
    await _player.pause();
    await _player.setSpeed(speed);
    queue.add(items);
    if (items.isEmpty) {
      mediaItem.add(null);
      await _player.stop();
      return;
    }
    await _player.setAudioSources(
      [for (final item in items) sourceFor(item)],
      initialIndex: index,
      initialPosition: position,
    );
    _publishMediaItem(index);
  }

  /// Chaves de `MediaItem.extras` com o arquivo e, em capítulos internos,
  /// o trecho dele. Sem extras, o id do item é o URI do arquivo.
  static const uriKey = 'uri';
  static const startKey = 'startMs';
  static const endKey = 'endMs';

  /// Fonte de áudio de um item da fila: o arquivo inteiro ou, com início e
  /// fim, só o trecho do capítulo interno.
  static AudioSource sourceFor(MediaItem item) {
    final extras = item.extras ?? const <String, dynamic>{};
    final uri = Uri.parse(extras[uriKey] as String? ?? item.id);
    final start = extras[startKey] as int?;
    final end = extras[endKey] as int?;
    if (start == null || end == null) return AudioSource.uri(uri);
    return ClippingAudioSource(
      child: AudioSource.uri(uri),
      start: Duration(milliseconds: start),
      end: Duration(milliseconds: end),
      duration: Duration(milliseconds: end - start),
    );
  }

  /// Troca os textos e a capa da fila sem recarregar o áudio (o livro foi
  /// editado). Ignorado se a fila mudou de tamanho.
  void updateItems(List<MediaItem> items) {
    if (items.length != queue.value.length) return;
    queue.add(items);
    _publishMediaItem(_player.currentIndex);
  }

  /// Descarrega o livro e esconde a notificação.
  Future<void> unload() async {
    await _player.stop();
    queue.add(const []);
    mediaItem.add(null);
  }

  /// Começa a tocar e retorna logo. O `Future` de `AudioPlayer.play()` só
  /// termina quando a reprodução pausa ou para; aguardá-lo travaria quem
  /// chama (ex.: a tela de capítulos nunca voltaria ao Player).
  @override
  Future<void> play() async {
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> skipToQueueItem(int index) =>
      seekInChapter(index, Duration.zero);

  /// Vai para [position] dentro do capítulo [index] (marcadores).
  Future<void> seekInChapter(int index, Duration position) async {
    if (index < 0 || index >= queue.value.length) return;
    await _player.seek(position, index: index);
  }

  @override
  Future<void> skipToNext() async {
    final next = SkipRules.nextChapter(currentIndex, queue.value.length);
    if (next != null) await skipToQueueItem(next);
  }

  @override
  Future<void> skipToPrevious() => skipToQueueItem(
    SkipRules.previousChapter(currentIndex, _player.position),
  );

  @override
  Future<void> rewind() => _player.seek(SkipRules.rewind(_player.position));

  @override
  Future<void> fastForward() =>
      _player.seek(SkipRules.fastForward(_player.position, _player.duration));

  @override
  Future<void> stop() async {
    await onBeforeStop?.call();
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    // Fechado pelo multitarefa: salva e encerra se não estiver tocando.
    await onBeforeStop?.call();
    if (!_player.playing) await stop();
  }

  /// Fim do último capítulo: pausa e mantém o livro carregado no fim.
  void _onProcessingState(ProcessingState state) {
    if (state == ProcessingState.completed && _player.playing) {
      unawaited(_player.pause());
    }
  }

  void _publishMediaItem(int? index) {
    final items = queue.value;
    if (index == null || index < 0 || index >= items.length) return;
    final duration = _player.duration;
    final item = items[index];
    mediaItem.add(
      duration != null && item.duration == null
          ? item.copyWith(duration: duration)
          : item,
    );
  }

  void _publishDuration(Duration? duration) {
    final item = mediaItem.value;
    if (duration == null || item == null || item.duration == duration) return;
    mediaItem.add(item.copyWith(duration: duration));
  }

  void _publishState([PlaybackEvent? _]) {
    final playing = _player.playing;
    final index = _player.currentIndex;
    final count = queue.value.length;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious.copyWith(label: _labels.previous),
          MediaControl.rewind.copyWith(label: _labels.rewind),
          if (playing)
            MediaControl.pause.copyWith(label: _labels.pause)
          else
            MediaControl.play.copyWith(label: _labels.play),
          MediaControl.fastForward.copyWith(label: _labels.forward),
          MediaControl.skipToNext.copyWith(label: _labels.next),
        ],
        androidCompactActionIndices: const [1, 2, 3],
        systemActions: {
          MediaAction.seek,
          MediaAction.rewind,
          MediaAction.fastForward,
          if (index != null && index > 0) MediaAction.skipToPrevious,
          if (index != null && index + 1 < count) MediaAction.skipToNext,
        },
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: index,
      ),
    );
  }

  Future<void> dispose() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _player.dispose();
  }
}
