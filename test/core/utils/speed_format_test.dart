import 'package:echoes/core/utils/speed_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('vírgula decimal e sem zeros à direita', () {
    expect(formatSpeed(1), '1×');
    expect(formatSpeed(0.8), '0,8×');
    expect(formatSpeed(1.25), '1,25×');
    expect(formatSpeed(1.5), '1,5×');
    expect(formatSpeed(2), '2×');
  });
}
