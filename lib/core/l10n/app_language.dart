import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLanguage { spanish, english }

class AppLanguageController extends Notifier<AppLanguage> {
  @override
  AppLanguage build() => AppLanguage.spanish;

  void select(AppLanguage language) {
    state = language;
  }
}

final appLanguageProvider =
    NotifierProvider<AppLanguageController, AppLanguage>(
      AppLanguageController.new,
    );

class AppLanguageScope extends InheritedWidget {
  const AppLanguageScope({
    required this.language,
    required super.child,
    super.key,
  });

  final AppLanguage language;

  static AppLanguage of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppLanguageScope>();
    return scope?.language ?? AppLanguage.spanish;
  }

  @override
  bool updateShouldNotify(AppLanguageScope oldWidget) {
    return language != oldWidget.language;
  }
}

String tx(BuildContext context, String spanish, String english) {
  return AppLanguageScope.of(context) == AppLanguage.english
      ? english
      : spanish;
}

/// Translates explicit UI copy only. Never pass arbitrary user data here.
String tr(BuildContext context, String text) {
  if (AppLanguageScope.of(context) != AppLanguage.english) return text;
  final exact = _englishCopy[text];
  if (exact != null) return exact;
  final maxLength = RegExp(
    r'^El (correo|identificador|nombre) admite hasta (\d+) caracteres\.$',
  ).firstMatch(text);
  if (maxLength != null) {
    final subject = {
      'correo': 'email',
      'identificador': 'identifier',
      'nombre': 'name',
    }[maxLength[1]];
    return 'The $subject allows up to ${maxLength[2]} characters.';
  }
  final location = RegExp(r'^La ubicación admite hasta (\d+) caracteres\.$')
      .firstMatch(text);
  if (location != null) {
    return 'The location allows up to ${location[1]} characters.';
  }
  final bound = RegExp(r'^El (máximo|mínimo) permitido es (\d+) (ppm|dB)\.$')
      .firstMatch(text);
  if (bound != null) {
    return 'The ${bound[1] == 'máximo' ? 'maximum' : 'minimum'} allowed is ${bound[2]} ${bound[3]}.';
  }
  return text;
}

String? translatedError(BuildContext context, String? error) =>
    error == null ? null : tr(context, error);

const _englishCopy = <String, String>{
  'Nombre': 'Name',
  'Correo': 'Email',
  'Áreas': 'Areas',
  "Actividad de actuadores": "Actuator activity",
  "Agregar dispositivo": "Add device",
  "Alerta activa": "Active alert",
  "Asociando al área...": "Associating with area...",
  "Cancelar": "Cancel",
  "Confirmar": "Confirm",
  "Configuración de la planta": "Plant setup",
  "Configuración guardada": "Settings saved",
  "Configurar otra vez": "Configure again",
  "Configurar umbrales": "Set thresholds",
  "Confirmar contraseña": "Confirm password",
  "Contraseña": "Password",
  "Copiar secreto": "Copy secret",
  "Correo corporativo": "Work email",
  "Crear área": "Create area",
  "Código de recuperación": "Recovery code",
  "Dispositivo registrado": "Device registered",
  "Editar nombre y ubicación": "Edit name and location",
  "Editar área": "Edit area",
  "El dispositivo dejará de tener credenciales válidas.":
      "The device will no longer have valid credentials.",
  "El dispositivo fue registrado, pero no pudo asociarse al área.":
      "The device was registered but could not be associated with the area.",
  "El dispositivo ya no se encuentra disponible.":
      "The device is no longer available.",
  "El enlace o código de recuperación no es válido o ha expirado.":
      "The recovery link or code is invalid or has expired.",
  "El inventario no se encuentra disponible.":
      "The inventory is not available.",
  "El tipo es obligatorio": "The type is required",
  "El área ya no se encuentra disponible.": "The area is no longer available.",
  "Entero de 1 a 140 dB. El cero no es válido.":
      "Whole number from 1 to 140 dB. Zero is not valid.",
  "Entero de 1 a 50000 ppm. El cero no es válido.":
      "Whole number from 1 to 50000 ppm. Zero is not valid.",
  "Guardar cambios": "Save changes",
  "Guardar configuración": "Save settings",
  "Hasta 120 caracteres": "Up to 120 characters",
  "Hasta 200 caracteres": "Up to 200 characters",
  "Hasta 64 caracteres. Se conservan tal como están.":
      "Up to 64 characters. Characters are preserved.",
  "Identificador": "Identifier",
  "Ingresa a SafePlant con tus credenciales de equipo.":
      "Sign in to SafePlant with your team credentials.",
  "Iniciar sesión": "Sign in",
  "Inventario de dispositivos": "Device inventory",
  "Ir a iniciar sesión": "Go to sign in",
  "La contraseña fue restablecida.": "Your password has been reset.",
  "La sesión no permite completar la solicitud.":
      "Your session cannot complete the request.",
  "La sesión no permite consultar el estado operativo.":
      "Your session cannot access operating status.",
  "Los valores ingresados no son válidos.": "The entered values are not valid.",
  "Límite de CO₂": "CO₂ threshold",
  "Límite de ruido": "Noise threshold",
  "MONITOREO INDUSTRIAL": "INDUSTRIAL MONITORING",
  "Mostrar contraseña": "Show password",
  "Nueva contraseña": "New password",
  "Nueva área": "New area",
  "Nombre del área": "Area name",
  "Ocultar contraseña": "Hide password",
  "No configurado": "Not configured",
  "No hay acciones recientes de actuadores.": "No recent actuator activity.",
  "No hay alertas activas.": "No active alerts.",
  "No hay dispositivos asociados.": "No associated devices.",
  "No hay dispositivos registrados.": "No registered devices.",
  "No hay información operativa disponible.":
      "No operating information is available.",
  "No hay telemetría reciente disponible para esta área.":
      "No recent telemetry is available for this area.",
  "No hay áreas.": "No areas.",
  "No se pudo actualizar el riesgo reciente.":
      "Recent risk could not be refreshed.",
  "No se pudo actualizar la actividad de actuadores.":
      "Actuator activity could not be refreshed.",
  "No se pudo actualizar las alertas.": "Alerts could not be refreshed.",
  "No se pudo completar la solicitud.": "The request could not be completed.",
  "No se pudo conectar con el servidor.": "Could not connect to the server.",
  "No se pudo obtener el estado operativo.":
      "Operating status could not be loaded.",
  "No se pudo obtener la actividad de actuadores.":
      "Actuator activity could not be loaded.",
  "No se pudo obtener las alertas activas.":
      "Active alerts could not be loaded.",
  "No se pudo obtener las lecturas recientes.":
      "Recent readings could not be loaded.",
  "No se pudo revocar el dispositivo.": "The device could not be revoked.",
  "No tiene permiso para revocar este dispositivo.":
      "You do not have permission to revoke this device.",
  "Recuperar acceso": "Recover access",
  "Registrando dispositivo...": "Registering device...",
  "Registrar dispositivo": "Register device",
  "Reintentar": "Retry",
  "Reintentar asociación": "Retry association",
  "Restablecer contraseña": "Reset password",
  "Resultado: Aplicado": "Result: Applied",
  "Resultado: Fallo": "Result: Failed",
  "Revisa tu correo para continuar con la recuperación.":
      "Check your email to continue account recovery.",
  "Revocar dispositivo": "Revoke device",
  "Revocar": "Revoke",
  "Se guarda tal como la escribes, incluidos los espacios.":
      "Stored exactly as entered, including spaces.",
  "Se ignoran los espacios al inicio y al final.":
      "Leading and trailing spaces are ignored.",
  "Secreto copiado": "Secret copied",
  "Secreto del aparato": "Device secret",
  "Sin datos": "No data",
  "Sin lectura reciente": "No recent reading",
  "Tipo no disponible": "Type unavailable",
  "Tu planta segura,\nestés donde estés.":
      "Your plant, protected\nwherever you are.",
  "Ubicación": "Location",
  "Ver ficha": "View area",
  "Ver umbrales y dispositivos": "View thresholds and devices",
  "Volver a la ficha": "Back to area",
  "Vence": "Expires",
  "Ya existe un dispositivo con ese identificador.":
      "A device with that identifier already exists.",
  "Ya existe un área con ese nombre.": "An area with that name already exists.",
  "Ya tengo un código": "I already have a code",
  "¿Olvidaste tu contraseña?": "Forgot your password?",
  "¿Revocar este dispositivo?": "Revoke this device?",
  "Área creada": "Area created",
  "Área": "Area",
  "Última lectura: Sin datos": "Last reading: No data",
  "Últimas lecturas": "Latest readings",
  "Actuador": "Actuator",
  "Tipo": "Type",
  "Sensor": "Sensor",
  "Activo": "Active",
  "Revocado": "Revoked",
  "Vencido": "Expired",
  "Credenciales inválidas": "Invalid credentials",
  "Acceso no permitido": "Access denied",
  "La sesión expiró": "Your session has expired",
  "No hay conexión": "No connection",
  "No se pudo iniciar sesión": "Could not sign in",
  "Sesión iniciada": "Signed in",
  "El correo es obligatorio": "Email is required",
  "El correo no puede contener espacios.": "Email cannot contain spaces.",
  "Ingresa un correo válido.": "Enter a valid email address.",
  "La contraseña es obligatoria": "Password is required",
  "Confirma la contraseña": "Confirm your password",
  "Las contraseñas no coinciden": "Passwords do not match",
  "El código es obligatorio": "The code is required",
  "El identificador es obligatorio": "The identifier is required",
  "El nombre es obligatorio": "The name is required",
  "La ubicación es obligatoria": "The location is required",
  "El valor es obligatorio": "A value is required",
  "No se aceptan valores negativos.": "Negative values are not allowed.",
  "Ingresa un número entero, sin decimales.":
      "Enter a whole number, without decimals.",
  "Estos límites deciden cuándo hay exceso de gas o de ruido.":
      "These thresholds determine when gas or noise is too high.",
  "Copiá o anotá este valor ahora. No se guarda en el teléfono y no se volverá a mostrar.": "Copy or write down this value now. It is not stored on the phone and will not be shown again.",
  "Dispositivos": "Devices",
  "Ruido": "Noise",
  "Presencia": "Presence",
  "Rango permitido: 1 a 140 dB": "Allowed range: 1 to 140 dB",
  "Rango permitido: 1 a 50000 ppm": "Allowed range: 1 to 50000 ppm",
  "tu.nombre@empresa.com": "your.name@company.com",
  "Sin área": "No area",
  "Retirado": "Cleared",
  "Código": "Code",
  "Correo electrónico": "Email",
  "Secreto del dispositivo": "Device secret",
};
