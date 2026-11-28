/// Velocidade com vírgula decimal e sem zeros à direita: "1×", "0,8×",
/// "1,25×".
String formatSpeed(double speed) {
  var text = speed.toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  return '${text.replaceAll('.', ',')}×';
}
