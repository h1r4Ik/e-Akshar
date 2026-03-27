import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/pages/vouchers.dart';
import 'package:e_akshar/pages/single_ledger.dart';
import 'package:e_akshar/pages/txns.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:e_akshar/firebase_options.dart';
import 'package:e_akshar/pages/home.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/pages/login.dart';
import 'package:e_akshar/pages/passkey_lock.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/widget/sidebar.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/providers/theme_provider.dart';
import 'package:e_akshar/pages/single_group.dart';
import 'package:e_akshar/pages/multiple_group.dart';
import 'package:e_akshar/pages/multiple_ledger.dart';
import 'package:e_akshar/pages/vouchers_types.dart';
import 'package:e_akshar/widget/responsive_home.dart';
import 'package:e_akshar/services/temp_file_helper.dart';
import 'dart:async';
// or correct path
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
    await cleanupOldTempPdfs();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  SharedPreferences prefs = await SharedPreferences.getInstance();
  bool isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
  runApp(MyApp(isLoggedIn: isLoggedIn));
}

class MyApp extends StatefulWidget {
  final bool isLoggedIn;
  const MyApp({super.key, required this.isLoggedIn});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  bool _isUnlocked = false;
  late FocusNode _rootFocusNode;
  DateTime? _pausedAt;
  // Adjust lock delay as needed
  final Duration _lockDelay = const Duration(seconds: 60);
  // Foreground inactivity timer (locks when app is idle in foreground)
  Timer? _inactivityTimer;
  final Duration _inactivityDelay = const Duration(seconds: 120);

  void _handleUnlock() {
    setState(() {
      _isUnlocked = true;
    });
    _startInactivityTimer();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rootFocusNode = FocusNode();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelInactivityTimer();
    _rootFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Record when app went away
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      // Lock if been away longer than configured delay
      if (_pausedAt != null) {
        final elapsed = DateTime.now().difference(_pausedAt!);
        if (elapsed >= _lockDelay) {
          setState(() {
            _isUnlocked = false;
            _cancelInactivityTimer();
          });
        }
        else {
          // resumed quickly; restart inactivity timer if already unlocked
          if (_isUnlocked) _resetInactivityTimer();
        }
      }
    }
  }

  void _startInactivityTimer() {
    _cancelInactivityTimer();
    _inactivityTimer = Timer(_inactivityDelay, () {
      if (mounted) {
        setState(() {
          _isUnlocked = false;
        });
      }
    });
  }

  void _resetInactivityTimer() {
    if (!_isUnlocked) return;
    _startInactivityTimer();
  }

  void _cancelInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFf9fdff),
              primaryColor: const Color(0xFF8DC6FB),
              cardColor: Colors.white,
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFFf9fdff),
                elevation: 0,
                iconTheme: IconThemeData(color: Color(0xFF4F5056)),
                titleTextStyle: TextStyle(
                  color: Color(0xFF1E3A5F),
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              iconTheme: const IconThemeData(color: Color(0xFF4F5056)),
              colorScheme: const ColorScheme.light(
                secondary: Color(0xFF8DC6FB),
                tertiary: Color(0xFF4F5056),
                primary: Color(0xFF1E3A5F),
                surface: Colors.white,
              ),
            ),
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF121212),
              primaryColor: const Color(0xFF8DC6FB),
              cardColor: const Color(0xFF1E1E1E),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF1E1E1E),
                elevation: 0,
                iconTheme: IconThemeData(color: Color(0xFFE0E0E0)),
                titleTextStyle: TextStyle(
                  color: Color(0xFF8DC6FB),
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              iconTheme: const IconThemeData(color: Color(0xFFE0E0E0)),
              colorScheme: const ColorScheme.dark(
                secondary: Color(0xFF8DC6FB),
                tertiary: Color(0xFF5B7EAA),
                primary: Color(0xFF8DC6FB),
                surface: Color(0xFF1E1E1E),
              ),
            ),
            themeMode: themeProvider.isDarkMode ? ThemeMode.light : ThemeMode.light,
            builder: (context, child) {
              return Listener(
                onPointerDown: (_) => _resetInactivityTimer(),
                child: RawKeyboardListener(
                  focusNode: _rootFocusNode,
                  autofocus: true,
                  onKey: (event) {
                    //  UNIVERSAL ESC - Works everywhere
                    if (event is RawKeyDownEvent &&
                        event.logicalKey.keyLabel == 'Escape') {
                      // Unfocus any text field
                      FocusScope.of(context).unfocus();
                      // Clear any overlays (snackbars, tooltips)
                      ScaffoldMessenger.of(context).clearSnackBars();
                    }
                  },
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: WillPopScope(
              onWillPop: () async {
                // Show confirmation dialog when user attempts to exit (back button / system pop)
                return await _confirmExit(context);
              },
              child: widget.isLoggedIn
                  ? Stack(
                      children: [
                        const ResponsiveHome(),
                        // Show PasskeyLock as an overlay when locked so the underlying
                        // app state (navigation, scroll, forms) remains intact.
                        if (!_isUnlocked) PasskeyLock(onUnlock: _handleUnlock),
                      ],
                    )
                  : const LogIn(),
            ),
          );
        },
      ),
    );
  }

  Future<bool> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Exit e-Akshar'),
        content: const Text('Are you sure you want to exit the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );

    if (shouldExit == true) {
      SystemNavigator.pop();
      return true;
    }
    return false;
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
                        case 4:
                          return SingleGroup();
                        case 5:
                          return MultipleGroup();
                        case 6:
                          return AddVoucher();
                        case 7:
                          return Billing();
                        case 8:
                          return SingleLedgerScreen();
                        case 9:
                          return MultipleLedgerScreen();
                        case 10:
                          return VoucherType();
                        case 11:
                          return Transactions();
                        case 12:
                          return AccountBook();
                        case 13:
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
