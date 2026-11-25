import 'package:flutter/material.dart';
import 'package:mi_semana/core/navigation/notification_router.dart';
import 'package:mi_semana/core/services/notification_service.dart';
import 'package:mi_semana/core/startup/app_initializer.dart';
import 'package:mi_semana/core/startup/app_startup_manager.dart';
import 'package:mi_semana/core/startup/startup_result.dart';
import 'package:mi_semana/core/ui/screens/notification_intro_screen.dart';
import 'package:mi_semana/features/work/domain/usecases/verificar_registro_ayer.dart';
import 'package:mi_semana/features/work/presentation/screens/calendar_screen.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/calendar_viewmodel.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/catalog_work_viewmodel.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/weekly_summary_viewmodel.dart';
import 'package:provider/provider.dart';

// -----------------------------------------------------------------------------
// SPLASH SCREEN
// -----------------------------------------------------------------------------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _startupManager = AppStartupManager();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startApp();
    });
  }

  Future<void> _startApp() async {
    if (_initialized) return;
    _initialized = true;

    final catalogVM = context.read<CatalogWorkViewmodel>();
    final calendarVM = context.read<CalendarViewModel>();
    final summaryVM = context.read<WeeklySummaryViewmodel>();
    final verificarAyer = context.read<VerificarRegistroAyer>();

    final initializer = AppInitializer(
      catalogVM: catalogVM,
      calendarVM: calendarVM,
      summaryVM: summaryVM,
      verificarRegistroAyer: verificarAyer,
    );

    try {
      await initializer.initialize();

      final notificationResponse =
          NotificationService.initialNotificationResponse;

      if (notificationResponse != null) {
        NotificationService.initialNotificationResponse = null;

        if (!mounted) return;

        NotificationRouter.openFromResponse(notificationResponse);
        return;
      }

      final result = await _startupManager.determineStartupRoute();

      await Future.delayed(const Duration(milliseconds: 800));

      if (!mounted) return;

      switch (result) {
        case StartupResult.showNotificationIntro:
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const NotificationIntroScreen()),
          );
          break;

        case StartupResult.goToHome:
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const CalendarScreen()),
          );
          break;
      }
    } catch (e) {
      debugPrint("Error en inicialización: $e");

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const CalendarScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: primaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/app_icon.png',
                  width: 100,
                  height: 100,
                ),
                const SizedBox(width: 20),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mi Chamba',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Registro y Recordatorios',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 80),
            const SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
