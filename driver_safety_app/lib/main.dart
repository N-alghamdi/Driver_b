import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/detection_service.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'widgets/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // disable network fetching so fonts load from local bundle
  GoogleFonts.config.allowRuntimeFetching = false;

  // initialize firebase before anything runs
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const DriverSafetyApp());
}

class DriverSafetyApp extends StatelessWidget {
  const DriverSafetyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProxyProvider<AuthService, DetectionService>(
          // proxy provider is needed because detectionService depends on auth
          // when user logs in, it passes the userId to detection service
          create: (_) => DetectionService(null),
          update: (_, auth, prev) {
            if (prev != null) {
              prev.updateUser(auth.userId);
              return prev;
            } else {
              DetectionService newService = DetectionService(null);
              newService.updateUser(auth.userId);
              return newService;
            }
          },
        ),
      ],
      child: MaterialApp(
        title: 'Driver Safety Monitor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const AppGate(),
      ),
    );
  }
}

// AppGate decides which screen to show based on firebase auth state
// shows splash screen for 2 seconds first, then routes to login or home
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) return const SplashScreen();

    // stream builder listen to firebase all the time
    // if it see user it go to main shell, if no user it go to login screen
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        if (snapshot.hasData) {
          // User is signed in
          return const MainShell();
        }
        // Not signed in
        return const LoginScreen();
      },
    );
  }
}
//flutter\bin\flutter.bat run -d chrome
