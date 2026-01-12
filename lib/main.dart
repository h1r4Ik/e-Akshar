import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:e_akshar/firebase_options.dart';
import 'package:e_akshar/pages/home.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/pages/login.dart';
// or correct path


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SharedPreferences prefs = await SharedPreferences.getInstance();
  bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFf9fdff),
        primaryColor: const Color(
          0xFF8DC6FB,
        ), //  Color.fromARGB(255, 141, 198, 251)
        cardColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFf9fdff),
          elevation: 0, // No shadow for app bar
          iconTheme: IconThemeData(color: Color(0xFF4F5056)),
          titleTextStyle: TextStyle(
            color: Color(0xFF1A2D90),
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        iconTheme: const IconThemeData(
          color: Color(0xFF4F5056), // for other icons
        ),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF8DC6FB),
          secondary: Color(0xFF4F5056),
          surface: Colors.white, // Card color
        ),
      ),
      // home: const Home(),
      home: isLoggedIn? const Home() : const LogIn(),
    );
  }
}

