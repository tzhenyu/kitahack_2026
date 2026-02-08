import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show kDebugMode, kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/pin_screen.dart';
import 'screens/pin_setup_screen.dart';
import 'screens/parent_home.dart';
import 'screens/child_home.dart';
import 'screens/onboarding_screen.dart';
import 'screens/child_select.dart';
import 'screens/detach_screen.dart';
// auth service imported where needed in screens

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    String host = 'localhost';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      host = '10.0.2.2'; // Android emulator -> host machine
    }
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jambat',
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/pin': (context) => const PinScreen(),
        '/pin_setup': (context) => const PinSetupScreen(),
        '/parent': (context) => const ParentHome(),
        '/child': (context) => const ChildHome(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/select_child': (context) => const ChildSelect(),
        '/detach': (context) => const DetachScreen(),
      },
    );
  }
}
