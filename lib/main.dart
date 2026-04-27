import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:focus/services/database_service.dart';
import 'package:focus/services/auth_service.dart';
import 'package:focus/services/session_service.dart';
import 'package:focus/services/scanner_service.dart';
import 'package:focus/utils/constants.dart';
import 'package:focus/theme/app_theme.dart';
import 'providers/navigation_provider.dart';
import 'screens/main_screen.dart';
import 'screens/login_screen.dart';
import 'screens/payment/payment_screen.dart';
import 'screens/receipt/receipt_screen.dart';
import 'screens/billing/billing_hub_screen.dart';
import 'screens/billing/view_all_billings_screen.dart';
import 'screens/camera_scanner/camera_scanner_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await DatabaseService.init();
  await AuthService().init();
  runApp(const FocusSupermarketApp());
}

class FocusSupermarketApp extends StatefulWidget {
  const FocusSupermarketApp({super.key});

  @override
  State<FocusSupermarketApp> createState() => _FocusSupermarketAppState();
}

class _FocusSupermarketAppState extends State<FocusSupermarketApp> with WidgetsBindingObserver {
  late final SessionService _sessionService;
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _sessionService = SessionService(
      onTimeout: () {
        if (navigatorKey.currentContext != null) {
          Navigator.pushNamedAndRemoveUntil(
            navigatorKey.currentContext!,
            '/login',
            (route) => false,
          );
        }
      },
    );
    WidgetsBinding.instance.addObserver(this);
    _sessionService.start();
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionService.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sessionService.resetTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: '/login',
        navigatorKey: navigatorKey,
        routes: {
          '/login': (context) => const LoginScreen(),
          '/billing': (context) => const BillingHubScreen(),
          '/main': (context) {
            final args = ModalRoute.of(context)!.settings.arguments as int?;
            if (args != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Provider.of<NavigationProvider>(context, listen: false).setIndex(args);
              });
            }
            return const MainScreen();
          },
          '/payment': (context) => const PaymentScreen(),
          '/receipt': (context) {
            final args = ModalRoute.of(context)!.settings.arguments as Map?;
            return ReceiptScreen(order: args?['order'], change: args?['change'] ?? 0);
          },
          '/camera_scanner': (context) {
            final args = ModalRoute.of(context)!.settings.arguments as Map?;
            return CameraScannerScreen(title: args?['title'] as String?);
          },
          '/view_all_billings': (context) => const ViewAllBillingsScreen(),
        },
      ),
    );
  }
}
