/// Velocidades de reprodução oferecidas ao usuário (FEATURES §9).
abstract final class PlaybackSpeed {
  static const double normal = 1;
  static const double min = 0.8;
  static const double max = 2;

  /// Opções da folha de velocidade, em ordem.
  static const List<double> options = [0.8, 1, 1.25, 1.5, 1.75, 2];

  /// Limita [speed] ao intervalo aceito; valores inválidos viram [normal].
  static double clamp(double speed) =>
      speed.isFinite && speed > 0 ? speed.clamp(min, max) : normal;

  /// Verdadeiro se [a] e [b] são a mesma opção (evita erro de ponto
  /// flutuante ao comparar a velocidade do player com as opções).
  static bool same(double a, double b) => (a - b).abs() < 0.001;
}
