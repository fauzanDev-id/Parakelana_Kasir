import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'config/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/pos_provider.dart';
import 'screens/customer_list_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/login_screen.dart';
import 'screens/order_list_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/receipt_screen.dart';
import 'screens/register_screen.dart';
import 'screens/report_screen.dart';
import 'screens/service_list_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/transaction_screen.dart';
import 'screens/set_pin_screen.dart';
import 'services/database_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set statusbar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize Indonesian date formatting locales
  await initializeDateFormatting('id_ID', null);

  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("Firebase initialized successfully.");
  } catch (e) {
    print("Firebase initialization skipped or failed: $e. Using offline mock DB.");
  }

  // Initialize DatabaseService BEFORE creating providers
  await DatabaseService.instance.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PosProvider()),
      ],
      child: const ParakelanaKasirApp(),
    ),
  );
}

class ParakelanaKasirApp extends StatefulWidget {
  const ParakelanaKasirApp({super.key});

  @override
  State<ParakelanaKasirApp> createState() => _ParakelanaKasirAppState();
}

class _ParakelanaKasirAppState extends State<ParakelanaKasirApp> {
  bool _isInitializing = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  Future<void> _initialize() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final posProvider = Provider.of<PosProvider>(context, listen: false);

      await authProvider.checkAuthStatus();

      if (authProvider.isAuthenticated) {
        await posProvider.loadAllData();
      }
    } catch (e) {
      print("Initialization error: $e");
      if (mounted) {
        setState(() => _hasError = true);
      }
    } finally {
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parakelana Kasir',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: _buildHome(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/lock': (context) => const LockScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/transaction': (context) => const TransactionScreen(),
        '/add_service': (context) => const ServiceListScreen(),
        '/customers': (context) => const CustomerListScreen(),
        '/orders': (context) => const OrderListScreen(),
        '/reports': (context) => const ReportScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/receipt': (context) => const ReceiptScreen(),
        '/set_pin': (context) => const SetPinScreen(),
      },
    );
  }

  Widget _buildHome() {
    if (_isInitializing) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    if (_hasError) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Gagal memuat aplikasi.\nSilakan restart.',
                style: TextStyle(color: Colors.white, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isInitializing = true;
                    _hasError = false;
                  });
                  _initialize();
                },
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final authProvider = Provider.of<AuthProvider>(context);
    if (authProvider.isAuthenticated) {
      // If PIN is empty, force user to set PIN first
      if (authProvider.currentUser?.pin.isEmpty ?? true) {
        return const SetPinScreen();
      }
      return authProvider.isLocked ? const LockScreen() : const DashboardScreen();
    } else {
      return const LoginScreen();
    }
  }
}
