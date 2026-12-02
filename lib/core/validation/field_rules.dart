/// Field rules taken from the Plant Monitoring and IAM services.
///
/// CO₂ and noise limits match [ThresholdService]: whole numbers only,
/// CO₂ from 1 to 50000 ppm and noise from 1 to 140 dB. Zero is below the
/// minimum, so it is rejected. Area name and location match [AreaService].
/// Device identifiers match [DeviceService]: trimmed text up to 64 characters,
/// with no extra character set. Email length matches the account column of
/// 320 characters. The server stores any non-empty email after trim and
/// lower-case; the app also requires one @ and a domain so a mistyped address
/// is not sent. Passwords are required and are never trimmed.
abstract final class FieldRules {
  static const co2MinPpm = 1;
  static const co2MaxPpm = 50000;
  static const noiseMinDb = 1;
  static const noiseMaxDb = 140;
  static const areaNameMaxLength = 120;
  static const areaLocationMaxLength = 200;
  static const deviceIdMaxLength = 64;
  static const emailMaxLength = 320;

  static String? co2Limit(String? value) {
    return _integerLimit(value, min: co2MinPpm, max: co2MaxPpm, unit: 'ppm');
  }

  static String? noiseLimit(String? value) {
    return _integerLimit(value, min: noiseMinDb, max: noiseMaxDb, unit: 'dB');
  }

  static int? parseCo2(String value) {
    return co2Limit(value) == null ? _parseWhole(value) : null;
  }

  static int? parseNoise(String value) {
    return noiseLimit(value) == null ? _parseWhole(value) : null;
  }

  /// Returns the integer when [value] is a finite whole number inside the
  /// inclusive range. Decimals, negatives, zero and magnitudes outside the
  /// range return null without converting an out-of-range magnitude.
  static int? wholeInRange(num value, int min, int max) {
    if (value is! int && (value is! double || !value.isFinite)) {
      return null;
    }
    if (value < min || value > max) {
      return null;
    }
    if (value != value.roundToDouble()) {
      return null;
    }
    return value.round();
  }

  static String? areaName(String? value) {
    return _requiredText(
      value,
      maxLength: areaNameMaxLength,
      emptyMessage: 'El nombre es obligatorio',
      longMessage: 'El nombre admite hasta $areaNameMaxLength caracteres.',
    );
  }

  static String? areaLocation(String? value) {
    return _requiredText(
      value,
      maxLength: areaLocationMaxLength,
      emptyMessage: 'La ubicación es obligatoria',
      longMessage:
          'La ubicación admite hasta $areaLocationMaxLength caracteres.',
    );
  }

  static String? normalizeAreaText(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.length > maxLength) {
      return null;
    }
    return trimmed;
  }

  static String? deviceId(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'El identificador es obligatorio';
    }
    if (trimmed.length > deviceIdMaxLength) {
      return 'El identificador admite hasta $deviceIdMaxLength caracteres.';
    }
    return null;
  }

  static String? normalizeDeviceId(String value) {
    return deviceId(value) == null ? value.trim() : null;
  }

  static String normalizeEmail(String value) {
    return value.trim().toLowerCase();
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'El correo es obligatorio';
    }
    if (trimmed.length > emailMaxLength) {
      return 'El correo admite hasta $emailMaxLength caracteres.';
    }
    if (RegExp(r'\s').hasMatch(trimmed)) {
      return 'El correo no puede contener espacios.';
    }
    final at = trimmed.indexOf('@');
    final domain = at < 0 ? '' : trimmed.substring(at + 1);
    final local = at < 0 ? '' : trimmed.substring(0, at);
    final domainParts = domain.split('.');
    final dotted =
        domainParts.length >= 2 && domainParts.every((part) => part.isNotEmpty);
    if (local.isEmpty || at != trimmed.lastIndexOf('@') || !dotted) {
      return 'Ingresa un correo válido.';
    }
    return null;
  }

  static String? requiredPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Confirma la contraseña';
    }
    if (value != password) {
      return 'Las contraseñas no coinciden';
    }
    return null;
  }

  static String? recoveryCode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El código es obligatorio';
    }
    return null;
  }

  static String? _requiredText(
    String? value, {
    required int maxLength,
    required String emptyMessage,
    required String longMessage,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return emptyMessage;
    }
    if (trimmed.length > maxLength) {
      return longMessage;
    }
    return null;
  }

  static String? _integerLimit(
    String? value, {
    required int min,
    required int max,
    required String unit,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'El valor es obligatorio';
    }
    if (text.startsWith('-')) {
      return 'No se aceptan valores negativos.';
    }
    if (!RegExp(r'^\d+$').hasMatch(text)) {
      return 'Ingresa un número entero, sin decimales.';
    }
    final withoutLeadingZeros = text.replaceFirst(RegExp(r'^0+'), '');
    final digits = withoutLeadingZeros.isEmpty ? '0' : withoutLeadingZeros;
    final ceiling = max.toString();
    final aboveMax =
        digits.length > ceiling.length ||
        (digits.length == ceiling.length && digits.compareTo(ceiling) > 0);
    if (aboveMax) {
      return 'El máximo permitido es $max $unit.';
    }
    final parsed = int.parse(digits);
    if (parsed < min) {
      return 'El mínimo permitido es $min $unit.';
    }
    return null;
  }

  static int? _parseWhole(String value) {
    final digits = value.trim().replaceFirst(RegExp(r'^0+'), '');
    return int.parse(digits.isEmpty ? '0' : digits);
  }
}
