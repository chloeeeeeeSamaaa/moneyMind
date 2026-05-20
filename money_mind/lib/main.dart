import 'dart:io';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/bill_provider.dart';
import 'providers/currency_provider.dart';
import 'providers/goal_provider.dart';
import 'providers/journal_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/transaction_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'services/connectivity_service.dart';
import 'services/local_database_service.dart';
import 'services/notification_service.dart';
import 'services/sync_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar brightness is now managed per-theme via AppBarTheme.systemOverlayStyle
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));

  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Manila'));

  // ── Firebase ─────────────────────────────────────────────────────────────
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // ── Hive local database ───────────────────────────────────────────────────
  await LocalDatabaseService.initialize();

  // ── Android alarm manager (must be before NotificationService) ────────────
  if (Platform.isAndroid) {
    await AndroidAlarmManager.initialize();
  }

  // ── Notifications ─────────────────────────────────────────────────────────
  await NotificationService().initialize();
  await _restoreReminderIfNeeded();

  // ── Currency preference ───────────────────────────────────────────────────
  final startupPrefs = await SharedPreferences.getInstance();
  final initialCurrency =
      startupPrefs.getString(AppConstants.currencySymbolKey) ?? '₱';

  // ── Connectivity + SyncManager ────────────────────────────────────────────
  await ConnectivityService().initialize();
  SyncManager.instance.initialize();

  runApp(MoneyMindApp(initialCurrency: initialCurrency));
}

Future<void> _restoreReminderIfNeeded() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final bool enabled = prefs.getBool(AppConstants.reminderEnabledKey) ?? false;
    final bool permGranted = prefs.getBool('notif_granted') ?? false;
    if (!enabled || !permGranted) return;

    final int hour = prefs.getInt(AppConstants.journalReminderHourKey) ?? 20;
    final int minute = prefs.getInt(AppConstants.journalReminderMinuteKey) ?? 0;
    await NotificationService().scheduleDailyJournalReminder(
      hour: hour,
      minute: minute,
    );
    debugPrint('✅ Reminder restored at startup: $hour:$minute');
  } catch (e) {
    debugPrint('Restore reminder error: $e');
  }
}

class MoneyMindApp extends StatelessWidget {
  final String initialCurrency;
  const MoneyMindApp({super.key, required this.initialCurrency});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => GoalProvider()),
        ChangeNotifierProvider(create: (_) => JournalProvider()),
        ChangeNotifierProvider(create: (_) => BillProvider()),
        ChangeNotifierProvider(create: (_) => CurrencyProvider(initialCurrency)),
      ],
      child: Consumer<ThemeProvider>(
        builder: (_, themeProvider, _) => MaterialApp(
          title: 'MoneyMind',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          home: const AppEntryPoint(),
        ),
      ),
    );
  }
}

class AppEntryPoint extends StatelessWidget {
  const AppEntryPoint({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.status == AuthStatus.initial) {
      return const _SplashScreen();
    }

    return authProvider.isAuthenticated
        ? const DashboardScreen()
        : const LoginScreen();
  }
}

class _SplashScreen extends StatefulWidget {
  const _SplashScreen();

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.primaryDark, AppTheme.primary, AppTheme.primaryLight],
          ),
        ),
        child: Stack(
          children: [
            // Decorative circles
            Positioned(top: -60, right: -60,
                child: _circle(200, Colors.white.withValues(alpha: 0.06))),
            Positioned(bottom: -40, left: -40,
                child: _circle(160, Colors.white.withValues(alpha: 0.05))),
            Positioned(top: 100, left: 30,
                child: _circle(60, Colors.white.withValues(alpha: 0.07))),

            // Center content
            Center(
              child: FadeTransition(
                opacity: _fade,
                child: ScaleTransition(
                  scale: _scale,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 90, height: 90,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3), width: 1.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Colors.white, size: 44,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text('MoneyMind',
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 32,
                              fontWeight: FontWeight.w700, color: Colors.white,
                              letterSpacing: -0.5)),
                      const SizedBox(height: 6),
                      Text('Journal & Financial Goal Tracker',
                          style: TextStyle(fontFamily: 'Poppins', fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.8))),
                    ],
                  ),
                ),
              ),
            ),

            // Loading dots at bottom
            Positioned(
              bottom: 60,
              left: 0, right: 0,
              child: FadeTransition(
                opacity: _fade,
                child: const _PulsingDots(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(
        width: size, height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

class _PulsingDots extends StatefulWidget {
  const _PulsingDots();

  @override
  State<_PulsingDots> createState() => _PulsingDotsState();
}

class _PulsingDotsState extends State<_PulsingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) {
            final offset = ((_ctrl.value - i * 0.2) % 1.0);
            final opacity = offset < 0.5 ? offset * 2 : (1.0 - offset) * 2;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8, height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: opacity.clamp(0.2, 1.0)),
              ),
            );
          },
        );
      }),
    );
  }
}
