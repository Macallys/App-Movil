import 'package:flutter_test/flutter_test.dart';
import 'package:safeplant_mobile/core/validation/field_rules.dart';

void main() {
  test('CO2 rejects empty, signed, zero, decimal, text and huge values', () {
    expect(FieldRules.co2Limit(''), 'El valor es obligatorio');
    expect(FieldRules.co2Limit('   '), 'El valor es obligatorio');
    expect(FieldRules.co2Limit('-1'), 'No se aceptan valores negativos.');
    expect(FieldRules.co2Limit('0'), 'El mínimo permitido es 1 ppm.');
    expect(
      FieldRules.co2Limit('1.5'),
      'Ingresa un número entero, sin decimales.',
    );
    expect(
      FieldRules.co2Limit('1,5'),
      'Ingresa un número entero, sin decimales.',
    );
    expect(
      FieldRules.co2Limit('800 ppm'),
      'Ingresa un número entero, sin decimales.',
    );
    expect(
      FieldRules.co2Limit('1e3'),
      'Ingresa un número entero, sin decimales.',
    );
    expect(
      FieldRules.co2Limit('999999999999999999999'),
      'El máximo permitido es 50000 ppm.',
    );
    expect(FieldRules.co2Limit('50001'), 'El máximo permitido es 50000 ppm.');
    expect(FieldRules.parseCo2('-4'), isNull);
    expect(FieldRules.parseCo2('0'), isNull);
  });

  test('CO2 accepts the inclusive integer bounds and surrounding spaces', () {
    expect(FieldRules.co2Limit('1'), isNull);
    expect(FieldRules.co2Limit('50000'), isNull);
    expect(FieldRules.co2Limit('  1320  '), isNull);
    expect(FieldRules.parseCo2('  0001320  '), 1320);
    expect(FieldRules.wholeInRange(1, 1, 50000), 1);
    expect(FieldRules.wholeInRange(50000, 1, 50000), 50000);
    expect(FieldRules.wholeInRange(-1, 1, 50000), isNull);
    expect(FieldRules.wholeInRange(0, 1, 50000), isNull);
    expect(FieldRules.wholeInRange(1.5, 1, 50000), isNull);
    expect(FieldRules.wholeInRange(double.infinity, 1, 50000), isNull);
  });

  test('noise uses 1 to 140 dB', () {
    expect(FieldRules.noiseLimit(''), 'El valor es obligatorio');
    expect(FieldRules.noiseLimit('-3'), 'No se aceptan valores negativos.');
    expect(FieldRules.noiseLimit('0'), 'El mínimo permitido es 1 dB.');
    expect(FieldRules.noiseLimit('1'), isNull);
    expect(FieldRules.noiseLimit('140'), isNull);
    expect(FieldRules.noiseLimit('141'), 'El máximo permitido es 140 dB.');
    expect(
      FieldRules.noiseLimit('70.2'),
      'Ingresa un número entero, sin decimales.',
    );
    expect(FieldRules.parseNoise(' 70 '), 70);
  });

  test('area text trims and enforces the server lengths', () {
    expect(FieldRules.areaName('   '), 'El nombre es obligatorio');
    expect(FieldRules.areaName('Horno'), isNull);
    expect(FieldRules.areaName('a' * 121), contains('120'));
    expect(FieldRules.areaLocation(''), 'La ubicación es obligatoria');
    expect(FieldRules.areaLocation('b' * 201), contains('200'));
    expect(FieldRules.normalizeAreaText('  Nave 1  ', 200), 'Nave 1');
    expect(FieldRules.normalizeAreaText('   ', 200), isNull);
  });

  test('device id keeps characters and rejects an empty or long value', () {
    expect(FieldRules.deviceId('  '), 'El identificador es obligatorio');
    expect(FieldRules.deviceId('nodo-1'), isNull);
    expect(FieldRules.deviceId('a' * 65), contains('64'));
    expect(FieldRules.normalizeDeviceId(' nodo-1 '), 'nodo-1');
  });

  test('email trims case and rejects a shape the field cannot send', () {
    expect(FieldRules.email('  '), 'El correo es obligatorio');
    expect(FieldRules.email('sin-arroba'), 'Ingresa un correo válido.');
    expect(
      FieldRules.email('a b@empresa.com'),
      'El correo no puede contener espacios.',
    );
    expect(FieldRules.email('supervisor1@gmail.com'), isNull);
    expect(
      FieldRules.normalizeEmail('  Supervisor1@Gmail.com  '),
      'supervisor1@gmail.com',
    );
  });

  test('password is required and is not trimmed', () {
    expect(FieldRules.requiredPassword(''), 'La contraseña es obligatoria');
    expect(FieldRules.requiredPassword(' secret '), isNull);
    expect(
      FieldRules.confirmPassword('secret', ' secret '),
      'Las contraseñas no coinciden',
    );
    expect(FieldRules.confirmPassword(' secret ', ' secret '), isNull);
  });
}
