import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'services/booking_provider.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize notification service
  await NotificationService.initialize();
  
  runApp(const WeddingRentalApp());
}

class WeddingRentalApp extends StatelessWidget {
  const WeddingRentalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BookingProvider()),
        ChangeNotifierProvider(create: (_) => SettingsService()..load()),
      ],
      child: MaterialApp(
        title: 'Wedding Rental Manager',
        theme: AppTheme.themeData,
        home: const AppGate(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

/// Shows the lock screen first when App Lock is enabled, otherwise the dashboard.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> with WidgetsBindingObserver {
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final settings = context.read<SettingsService>();
      if (settings.appLockEnabled) {
        setState(() => _unlocked = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsService>(
      builder: (context, settings, _) {
        if (!settings.isLoaded) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (settings.appLockEnabled && !_unlocked) {
          return LockScreen(onUnlocked: () => setState(() => _unlocked = true));
        }
        return const HomeScreen();
      },
    );
  }
}

