import 'package:echoes/features/player/domain/playback_speed.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clamp limita ao intervalo 0,8× a 2×', () {
    expect(PlaybackSpeed.clamp(0.5), 0.8);
    expect(PlaybackSpeed.clamp(3), 2);
    expect(PlaybackSpeed.clamp(1.25), 1.25);
  });

  test('clamp troca valores inválidos pela velocidade normal', () {
    expect(PlaybackSpeed.clamp(0), 1);
    expect(PlaybackSpeed.clamp(-1), 1);
    expect(PlaybackSpeed.clamp(double.nan), 1);
  });

  test('as opções ficam dentro do intervalo e incluem a normal', () {
    for (final s in PlaybackSpeed.options) {
      expect(PlaybackSpeed.clamp(s), s);
    }
    expect(PlaybackSpeed.options, contains(PlaybackSpeed.normal));
  });

  test('same tolera erro de ponto flutuante', () {
    expect(PlaybackSpeed.same(1.25, 1.2500001), isTrue);
    expect(PlaybackSpeed.same(1.25, 1.5), isFalse);
  });
}
