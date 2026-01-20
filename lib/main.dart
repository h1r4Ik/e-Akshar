import 'package:e_akshar/pages/agencies.dart';
import 'package:e_akshar/pages/billing.dart';
import 'package:e_akshar/pages/client.dart';
import 'package:e_akshar/pages/inventory.dart';
import 'package:e_akshar/pages/reports.dart';
import 'package:e_akshar/pages/salary.dart';
import 'package:e_akshar/pages/txns.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:e_akshar/firebase_options.dart';
import 'package:e_akshar/pages/home.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/pages/login.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/widget/sidebar.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/pages/portfolio.dart';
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
          secondary: Color(0xFF8DC6FB),
          tertiary: Color(0xFF4F5056),
          primary: Color(0xFF1A2D90),
          surface: Colors.white, // Card color
          
        ),
        
    
      ),
      // home: ResponsiveScaffold(),
      home: isLoggedIn ? ResponsiveScaffold() : const LogIn(),
    );
  }
}

class ResponsiveScaffold extends StatelessWidget {
  const ResponsiveScaffold({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // Wrap with Provider
      create: (_) => NavProvider(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 1024) {
            return Row(
              children: [
                Material(
                  color: Color(0xFF1E3A5F),
                  child: DesktopSidebar(),
                ),
                Expanded(
                  child: Consumer<NavProvider>(
                    // Listen to changes
                    builder: (context, navProvider, child) {
                      switch (navProvider.currentIndex) {
                        case 0:
                          return Billing();
                        case 1:
                          return Clients();
                        case 2:
                          return Portfolio();
                        case 3:
                          return Transactions();
                        case 4:
                          return Inventory();
                        case 5:
                          return Agency();
                        case 6:
                          return Reports();
                        case 7:
                          return Salary();
                        case 8:
                          return Profile();
                        default:
                          return Billing();
                      }
                    },
                  ),
                ),
              ],
            );
          } else {
            return Home(); // Your mobile screen
          }
        },
      ),
    );
  }
}
