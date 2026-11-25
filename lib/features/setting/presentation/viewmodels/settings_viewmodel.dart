import 'package:flutter/material.dart';
import 'package:mi_semana/core/services/notification_service.dart';
import 'package:mi_semana/core/state/base_vm_state_manager.dart';
import 'package:mi_semana/features/work/domain/usecases/verificar_registro_ayer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:app_settings/app_settings.dart';

class SettingsViewModel extends BaseVmStateManager {
  /// STORAGE KEYS
  static const String _notificationsEnabledKey = 'notifications_enabled';

  static const String _dailyRemindersKey = 'daily_reminders';
  static const String _dailyHourKey = 'daily_hour';
  static const String _dailyMinuteKey = 'daily_minute';

  static const String _weeklyRemindersKey = 'weekly_reminders';
  static const String _weeklyHourKey = 'weekly_hour';
  static const String _weeklyMinuteKey = 'weekly_minute';

  static const String _missedYesterdayRemindersKey =
      'missed_yesterday_reminders';
  static const String _missedYesterdayHourKey = 'missed_yesterday_hour';
  static const String _missedYesterdayMinuteKey = 'missed_yesterday_minute';

  /// DEFAULT VALUES
  static const int _defaultDailyHour = 20;
  static const int _defaultDailyMinute = 0;

  static const int _defaultWeeklyHour = 9; // 9:00 AM los domingos
  static const int _defaultWeeklyMinute = 0;

  static const int _defaultMissedYesterdayHour = 9; // 9:00 AM aviso de ayer
  static const int _defaultMissedYesterdayMinute = 0;

  /// INTERNAL STATE
  bool _notificationsEnabled = false;

  bool _dailyReminders = true;
  int _dailyHour = _defaultDailyHour;
  int _dailyMinute = _defaultDailyMinute;

  bool _weeklyReminders = true;
  int _weeklyHour = _defaultWeeklyHour;
  int _weeklyMinute = _defaultWeeklyMinute;

  bool _missedYesterdayReminders = true;
  int _missedYesterdayHour = _defaultMissedYesterdayHour;
  int _missedYesterdayMinute = _defaultMissedYesterdayMinute;

  bool _notificationServiceInitialized = false;

  final NotificationService _notificationService;
  final VerificarRegistroAyer? _verificarRegistroAyer;

  /// GETTERS - GENERAL
  bool get notificationsEnabled => _notificationsEnabled;

  /// GETTERS - DIARIO
  bool get dailyReminders => _dailyReminders;
  TimeOfDay get dailyReminderTime =>
      TimeOfDay(hour: _dailyHour, minute: _dailyMinute);
  String get dailyReminderFormatted {
    final h = _dailyHour.toString().padLeft(2, '0');
    final m = _dailyMinute.toString().padLeft(2, '0');
    return "$h:$m";
  }

  /// GETTERS - SEMANAL (DOMINGOS)
  bool get weeklyReminders => _weeklyReminders;
  TimeOfDay get weeklyReminderTime =>
      TimeOfDay(hour: _weeklyHour, minute: _weeklyMinute);
  String get weeklyReminderFormatted {
    final h = _weeklyHour.toString().padLeft(2, '0');
    final m = _weeklyMinute.toString().padLeft(2, '0');
    return "Dom $h:$m";
  }

  /// GETTERS - AVISO DE AYER
  bool get missedYesterdayReminders => _missedYesterdayReminders;
  TimeOfDay get missedYesterdayReminderTime =>
      TimeOfDay(hour: _missedYesterdayHour, minute: _missedYesterdayMinute);
  String get missedYesterdayReminderFormatted {
    final h = _missedYesterdayHour.toString().padLeft(2, '0');
    final m = _missedYesterdayMinute.toString().padLeft(2, '0');
    return "$h:$m";
  }

  /// CONSTRUCTOR
  SettingsViewModel(this._notificationService, [this._verificarRegistroAyer]) {
    _initialize();
  }

  /// INITIALIZATION
  Future<void> _initialize() async {
    await _initializeNotificationServiceIfNeeded();
    await _loadPreferences();
    await syncWithSystemPermissions();

    if (_notificationsEnabled) {
      await _rescheduleAllActiveNotifications();
    }

    notifyListeners();
  }

  Future<void> _initializeNotificationServiceIfNeeded() async {
    if (_notificationServiceInitialized) return;
    _notificationServiceInitialized = true;
  }

  /// PREFERENCES
  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();

    _notificationsEnabled = prefs.getBool(_notificationsEnabledKey) ?? false;

    // Diario
    _dailyReminders = prefs.getBool(_dailyRemindersKey) ?? true;
    _dailyHour = prefs.getInt(_dailyHourKey) ?? _defaultDailyHour;
    _dailyMinute = prefs.getInt(_dailyMinuteKey) ?? _defaultDailyMinute;

    // Semanal
    _weeklyReminders = prefs.getBool(_weeklyRemindersKey) ?? true;
    _weeklyHour = prefs.getInt(_weeklyHourKey) ?? _defaultWeeklyHour;
    _weeklyMinute = prefs.getInt(_weeklyMinuteKey) ?? _defaultWeeklyMinute;

    // Olvido de ayer
    _missedYesterdayReminders =
        prefs.getBool(_missedYesterdayRemindersKey) ?? true;
    _missedYesterdayHour =
        prefs.getInt(_missedYesterdayHourKey) ?? _defaultMissedYesterdayHour;
    _missedYesterdayMinute =
        prefs.getInt(_missedYesterdayMinuteKey) ?? _defaultMissedYesterdayMinute;

    // Guardar defaults si no existen
    if (!prefs.containsKey(_dailyHourKey)) {
      await prefs.setInt(_dailyHourKey, _dailyHour);
    }
    if (!prefs.containsKey(_dailyMinuteKey)) {
      await prefs.setInt(_dailyMinuteKey, _dailyMinute);
    }
    if (!prefs.containsKey(_weeklyHourKey)) {
      await prefs.setInt(_weeklyHourKey, _weeklyHour);
    }
    if (!prefs.containsKey(_weeklyMinuteKey)) {
      await prefs.setInt(_weeklyMinuteKey, _weeklyMinute);
    }
    if (!prefs.containsKey(_missedYesterdayHourKey)) {
      await prefs.setInt(_missedYesterdayHourKey, _missedYesterdayHour);
    }
    if (!prefs.containsKey(_missedYesterdayMinuteKey)) {
      await prefs.setInt(_missedYesterdayMinuteKey, _missedYesterdayMinute);
    }
  }

  Future<void> _savePreference(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  /// PERMISSIONS
  Future<bool> requestNotificationPermission() async {
    try {
      await _initializeNotificationServiceIfNeeded();
      return await _notificationService.requestPermissions();
    } catch (_) {
      return false;
    }
  }

  /// ENABLE / DISABLE NOTIFICATIONS
  Future<void> setNotificationsEnabled(bool value) async {
    await _initializeNotificationServiceIfNeeded();

    try {
      if (value) {
        await _enableNotifications();
      } else {
        await _disableNotifications();
      }

      notifyListeners();
    } catch (_) {
      emitMessage(
        "Error al cambiar configuración de notificaciones",
        success: false,
      );
      notifyListeners();
    }
  }

  Future<void> _enableNotifications() async {
    final status = await Permission.notification.status;

    if (status.isGranted) {
      _notificationsEnabled = true;
      await _savePreference(_notificationsEnabledKey, true);
      await _rescheduleAllActiveNotifications();
      emitMessage("Notificaciones activadas correctamente", success: true);
      return;
    }

    if (status.isPermanentlyDenied) {
      emitMessage("Redirigiendo a configuración del sistema", success: true);
      await _openNotificationSettings();
      return;
    }

    final granted = await _notificationService.requestPermissions();

    if (granted) {
      _notificationsEnabled = true;
      await _savePreference(_notificationsEnabledKey, true);
      await _rescheduleAllActiveNotifications();
      emitMessage("Notificaciones activadas correctamente", success: true);
    } else {
      emitMessage("Permisos de notificación denegados", success: false);
    }
  }

  Future<void> _disableNotifications() async {
    _notificationsEnabled = false;
    await _savePreference(_notificationsEnabledKey, false);
    await _notificationService.cancelAllNotifications();
    emitMessage("Notificaciones desactivadas", success: true);
  }

  Future<void> _rescheduleAllActiveNotifications() async {
    if (_dailyReminders) {
      await _notificationService.scheduleDailyNotification(
        hour: _dailyHour,
        minute: _dailyMinute,
      );
    }
    if (_weeklyReminders) {
      await _notificationService.scheduleWeeklyNotification(
        hour: _weeklyHour,
        minute: _weeklyMinute,
      );
    }
    await _rescheduleMissedYesterdayNotification();
  }

  Future<void> _rescheduleMissedYesterdayNotification() async {
    if (_missedYesterdayReminders) {
      final vra = _verificarRegistroAyer;
      if (vra != null) {
        await vra.sincronizarAlertasOlvido(
          notificationService: _notificationService,
          overrideHour: _missedYesterdayHour,
          overrideMinute: _missedYesterdayMinute,
        );
      } else {
        await _notificationService.scheduleMissedYesterdayNotification(
          hour: _missedYesterdayHour,
          minute: _missedYesterdayMinute,
        );
      }
    } else {
      await _notificationService.cancelMissedYesterdayNotification();
    }
  }

  /// SYSTEM SYNC
  Future<void> syncWithSystemPermissions() async {
    try {
      final status = await Permission.notification.status;

      if (!status.isGranted && _notificationsEnabled) {
        _notificationsEnabled = false;
        await _savePreference(_notificationsEnabledKey, false);
        await _notificationService.cancelAllNotifications();

        emitMessage(
          "Notificaciones desactivadas desde ajustes del sistema",
          success: true,
        );

        notifyListeners();
      }
    } catch (_) {}
  }

  // =========================================================================
  // GESTIÓN DE RECORDATORIO DIARIO
  // =========================================================================

  Future<void> setDailyReminders(bool value) async {
    if (!_notificationsEnabled) return;

    try {
      _dailyReminders = value;
      await _savePreference(_dailyRemindersKey, value);

      if (value) {
        await _notificationService.scheduleDailyNotification(
          hour: _dailyHour,
          minute: _dailyMinute,
        );
      } else {
        await _notificationService.cancelDailyNotification();
      }

      emitMessage(
        value
            ? "Recordatorios diarios activados"
            : "Recordatorios diarios desactivados",
        success: true,
      );

      notifyListeners();
    } catch (_) {
      emitMessage("Error al configurar recordatorios diarios", success: false);
      notifyListeners();
    }
  }

  Future<void> setDailyReminderTime(TimeOfDay time) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _dailyHour = time.hour;
      _dailyMinute = time.minute;

      await prefs.setInt(_dailyHourKey, _dailyHour);
      await prefs.setInt(_dailyMinuteKey, _dailyMinute);

      if (_notificationsEnabled && _dailyReminders) {
        await _notificationService.scheduleDailyNotification(
          hour: _dailyHour,
          minute: _dailyMinute,
        );
      }

      emitMessage("Hora del recordatorio diario actualizada", success: true);
      notifyListeners();
    } catch (_) {
      emitMessage("Error al actualizar la hora", success: false);
    }
  }

  // =========================================================================
  // GESTIÓN DE RESUMEN SEMANAL (DOMINGOS)
  // =========================================================================

  Future<void> setWeeklyReminders(bool value) async {
    if (!_notificationsEnabled) return;

    try {
      _weeklyReminders = value;
      await _savePreference(_weeklyRemindersKey, value);

      if (value) {
        await _notificationService.scheduleWeeklyNotification(
          hour: _weeklyHour,
          minute: _weeklyMinute,
        );
      } else {
        await _notificationService.cancelWeeklyNotification();
      }

      emitMessage(
        value
            ? "Resumen semanal de los domingos activado"
            : "Resumen semanal desactivado",
        success: true,
      );

      notifyListeners();
    } catch (_) {
      emitMessage("Error al configurar resumen semanal", success: false);
      notifyListeners();
    }
  }

  Future<void> setWeeklyReminderTime(TimeOfDay time) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _weeklyHour = time.hour;
      _weeklyMinute = time.minute;

      await prefs.setInt(_weeklyHourKey, _weeklyHour);
      await prefs.setInt(_weeklyMinuteKey, _weeklyMinute);

      if (_notificationsEnabled && _weeklyReminders) {
        await _notificationService.scheduleWeeklyNotification(
          hour: _weeklyHour,
          minute: _weeklyMinute,
        );
      }

      emitMessage(
        "Hora del resumen dominical actualizada a las ${_weeklyHour.toString().padLeft(2, '0')}:${_weeklyMinute.toString().padLeft(2, '0')}",
        success: true,
      );

      notifyListeners();
    } catch (_) {
      emitMessage("Error al actualizar la hora semanal", success: false);
    }
  }

  // =========================================================================
  // GESTIÓN DE AVISO DE AYER
  // =========================================================================

  Future<void> setMissedYesterdayReminders(bool value) async {
    if (!_notificationsEnabled) return;

    try {
      _missedYesterdayReminders = value;
      await _savePreference(_missedYesterdayRemindersKey, value);

      if (value) {
        await _rescheduleMissedYesterdayNotification();
      } else {
        await _notificationService.cancelMissedYesterdayNotification();
      }

      emitMessage(
        value ? "Aviso de olvido activado" : "Aviso de olvido desactivado",
        success: true,
      );

      notifyListeners();
    } catch (_) {
      emitMessage("Error al configurar aviso de olvido", success: false);
      notifyListeners();
    }
  }

  Future<void> setMissedYesterdayReminderTime(TimeOfDay time) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _missedYesterdayHour = time.hour;
      _missedYesterdayMinute = time.minute;

      await prefs.setInt(_missedYesterdayHourKey, _missedYesterdayHour);
      await prefs.setInt(_missedYesterdayMinuteKey, _missedYesterdayMinute);

      if (_notificationsEnabled && _missedYesterdayReminders) {
        await _rescheduleMissedYesterdayNotification();
      }

      emitMessage("Hora del aviso de olvido actualizada", success: true);
      notifyListeners();
    } catch (_) {
      emitMessage("Error al actualizar la hora", success: false);
    }
  }

  /// OPEN SYSTEM SETTINGS
  Future<void> _openNotificationSettings() async {
    try {
      emitMessage(
        "Activa 'Permitir notificaciones' y regresa a la aplicación",
        success: false,
      );

      await AppSettings.openAppSettings();
    } catch (_) {
      emitMessage(
        "Error al abrir configuración. Activa manualmente en Ajustes > Apps > Mi Chamba > Notificaciones",
        success: false,
      );
    }
  }
}
