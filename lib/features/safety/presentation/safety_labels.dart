import 'package:flutter/material.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/entities/actuator_state.dart';
import '../domain/entities/area_operational_status.dart';

String presenceLabel(
  PresenceState? state, [
  AppLanguage language = AppLanguage.spanish,
]) {
  final english = language == AppLanguage.english;
  return switch (state) {
    null => english ? 'No data' : 'Sin datos',
    PresenceState.detected => english ? 'Detected' : 'Detectada',
    PresenceState.cleared => english ? 'Clear' : 'Despejada',
  };
}

String severityLabel(
  ExposureSeverity severity, [
  AppLanguage language = AppLanguage.spanish,
]) {
  final english = language == AppLanguage.english;
  return switch (severity) {
    ExposureSeverity.none => english ? 'None' : 'Ninguna',
    ExposureSeverity.medium => english ? 'Medium' : 'Media',
    ExposureSeverity.high => english ? 'High' : 'Alta',
  };
}

Color severityColor(ExposureSeverity severity, ColorScheme scheme) {
  return switch (severity) {
    ExposureSeverity.none => scheme.onSurfaceVariant,
    ExposureSeverity.medium => AppColors.amber,
    ExposureSeverity.high => scheme.error,
  };
}

String measureLabel(
  num? value,
  String unit, [
  AppLanguage language = AppLanguage.spanish,
]) {
  if (value == null) {
    return language == AppLanguage.english ? 'No data' : 'Sin datos';
  }
  return '${_number(value)} $unit';
}

String actuatorSummary(
  ActuatorState actuator, [
  AppLanguage language = AppLanguage.spanish,
]) {
  return '${actuatorTypeLabel(actuator.type, language)} — '
      '${runStateLabel(actuator.runState, language)} — '
      '${modeLabel(actuator.mode, language)}';
}

String actuatorTypeLabel(
  ActuatorType type, [
  AppLanguage language = AppLanguage.spanish,
]) {
  final english = language == AppLanguage.english;
  return switch (type) {
    ActuatorType.extractor => 'Extractor',
    ActuatorType.siren => english ? 'Siren' : 'Sirena',
    ActuatorType.barrier => english ? 'Barrier' : 'Barrera',
  };
}

String runStateLabel(
  ActuatorRunState state, [
  AppLanguage language = AppLanguage.spanish,
]) {
  final english = language == AppLanguage.english;
  return switch (state) {
    ActuatorRunState.off => english ? 'Off' : 'Apagado',
    ActuatorRunState.on => english ? 'On' : 'Encendido',
    ActuatorRunState.deployed => english ? 'Deployed' : 'Desplegado',
    ActuatorRunState.retracted => english ? 'Retracted' : 'Replegado',
    ActuatorRunState.failed => english ? 'Failed' : 'Fallo',
  };
}

String modeLabel(
  ActuatorMode mode, [
  AppLanguage language = AppLanguage.spanish,
]) {
  final english = language == AppLanguage.english;
  return switch (mode) {
    ActuatorMode.auto => english ? 'Automatic' : 'Automático',
    ActuatorMode.overridden => 'Manual',
  };
}

String readingAgainstLimit({
  required String name,
  required num? value,
  required String unit,
  required num? limit,
  AppLanguage language = AppLanguage.spanish,
}) {
  final english = language == AppLanguage.english;
  final reading = value == null
      ? (english ? 'no reading' : 'sin lectura')
      : measureLabel(value, unit);
  if (limit == null) {
    return english
        ? '$name: $reading. Threshold not set.'
        : '$name: $reading. Umbral no configurado.';
  }
  final limitText = measureLabel(limit, unit);
  if (value == null) {
    return english
        ? '$name: no reading. Threshold $limitText.'
        : '$name: sin lectura. Umbral $limitText.';
  }
  final above = value >= limit;
  final state = english
      ? (above ? 'above the threshold' : 'within the threshold')
      : (above ? 'por encima del umbral' : 'dentro del umbral');
  return english
      ? '$name: $reading, $state ($limitText).'
      : '$name: $reading, $state ($limitText).';
}

String formatStatusDate(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}

String _number(num value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}
