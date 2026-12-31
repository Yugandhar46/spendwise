import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'finance_background.dart';
import 'firebase_options.dart';
import 'home_screen.dart';
import 'login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SpendWiseApp());
}

// ---------- The app ----------
class SpendWiseApp extends StatelessWidget {
  const SpendWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

// ---------- Splash screen ----------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthGate()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3949AB), Color(0xFF1A237E)],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('💰', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 12),
            Text(
              'SpendWise',
              style: GoogleFonts.pacifico(color: Colors.white, fontSize: 48),
            ),
            const SizedBox(height: 8),
            Text(
              'SMART EXPENSE TRACKER',
              style: GoogleFonts.poppins(
                color: Colors.white70,
                fontSize: 13,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 56),
            Container(width: 60, height: 2, color: Colors.white24),
            const SizedBox(height: 24),
            Text(
              'FOUNDED & DESIGNED BY',
              style: GoogleFonts.poppins(
                color: Colors.white54,
                fontSize: 12,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Yugandhar C',
              style: GoogleFonts.dancingScript(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Decides: login screen or home screen ----------
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        // Logged in. If a new account is still being set up, wait.
        return ValueListenableBuilder<bool>(
          valueListenable: signUpInProgress,
          builder: (context, settingUp, _) {
            if (settingUp) {
              return const Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Setting up your account...'),
                    ],
                  ),
                ),
              );
            }
            return PatternBackground(
              child: HomeScreen(
                user: FirebaseAuth.instance.currentUser ?? user,
              ),
            );
          },
        );
      },
    );
  }
}
