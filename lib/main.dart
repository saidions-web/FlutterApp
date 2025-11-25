import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Import des écrans
import 'package:service_app/screens/client/reservations_history_screen.dart';
import 'package:service_app/screens/client/SplashScreen.dart';
import 'screens/client/home_screen.dart';
import 'screens/welcome.dart';
import 'screens/auth/login.dart';
import 'screens/auth/register.dart';
import 'screens/client/profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔹 Initialisation Firebase
  await Firebase.initializeApp();

  // 🔥 Persistance Auth → garde l’utilisateur connecté même après fermeture de l'app
  await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aide de Quartier',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      initialRoute: '/splash',
      routes: {
        '/splash': (_) => const SplashScreen(),
        '/welcome': (_) => const WelcomeScreen(),
        '/login': (_) => LoginScreen(),
        '/register': (_) => RegisterScreen(),
        '/home': (_) => const HomeScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/historique': (_) => const ReservationsHistoryScreen(),
      },
    );
  }
}
