import 'package:e_akshar/pages/accountbook.dart';
import 'package:e_akshar/pages/add_voucher.dart';
import 'package:e_akshar/pages/passkey_lock.dart';
import 'package:e_akshar/pages/voucher_desktop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/pages/single_ledger.dart';
import 'package:e_akshar/pages/txns.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:e_akshar/firebase_options.dart';
import 'package:e_akshar/pages/home.dart';
import 'package:e_akshar/pages/notification.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/pages/login.dart';
import 'package:e_akshar/pages/profile.dart';
import 'package:e_akshar/widget/sidebar.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
import 'package:e_akshar/widget/connection_listener.dart';
import 'package:e_akshar/providers/theme_provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/pages/single_group.dart';
import 'package:e_akshar/pages/multiple_group.dart';
import 'package:e_akshar/pages/multiple_ledger.dart';
import 'package:e_akshar/pages/vouchers_types.dart';
import 'package:e_akshar/widget/responsive_home.dart';
import 'package:e_akshar/services/temp_file_helper.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:e_akshar/pages/settings.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:e_akshar/widget/update_dialog.dart';
import 'package:e_akshar/pages/manage_accounts.dart';
import 'dart:async';
import 'dart:io' show Platform;

// Global environment variables map
Map<String, String> envVars = {};


Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // 1. Load environment variables first, so that they are available when DefaultFirebaseOptions is accessed.
    await dotenv.load(fileName: ".env").timeout(const Duration(seconds: 3));

    // 2. Initialize Firebase, cleanup temp PDFs, and SharedPreferences in parallel.
    // Note: AppNotificationService depends on Firebase, so it is initialized after Firebase is ready.
    await Future.wait([
      Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform).timeout(const Duration(seconds: 3)),
      cleanupOldTempPdfs().timeout(const Duration(seconds: 3)),
      SharedPreferences.getInstance().timeout(const Duration(seconds: 3))
    ]).timeout(const Duration(seconds: 7));

    // 3. Now that Firebase is fully initialized, initialize AppNotificationService.
    await AppNotificationService.instance.initialize().timeout(const Duration(seconds: 3));
  } catch (e) {
    // If any of the above fail or timeout, we log it and CONTINUE.
    // This prevents the "infinite splash screen" hang.
    debugPrint("⚠️ Startup Initialization Error: $e");
  }

  try {
    envVars = dotenv.env;
  } catch (e) {
    debugPrint("⚠️ Failed to retrieve envVars from dotenv: $e");
    envVars = {};
  }

  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
        try {
          FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
        } catch (e) {
          debugPrint("Firebase Messaging init failed: $e");
        }
      }

  bool isLoggedIn = false;
  bool hasSeenOnboarding =false;

  try {
        final prefs = await SharedPreferences.getInstance().timeout(const Duration(seconds: 2));
        isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
        hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
      } catch (e) {
        debugPrint("Error loading preferences: $e");
      }


   // Custom ErrorWidget builder for release mode to avoid grey screen
  ErrorWidget.builder = (FlutterErrorDetails details) {
    bool inDebug = false;
    assert(() {
      inDebug = true;
      return true;
    }());
    if (inDebug) {
      return ErrorWidget(details.exception);
    }
    return Material(
      color: Colors.red.shade900,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'An unexpected error occurred:\n\n${details.exceptionAsString()}\n\n${details.stack?.toString() ?? ''}',
              style: const TextStyle(color: Colors.white, fontSize: 14),
              textDirection: TextDirection.ltr,
            ),
          ),
        ),
      ),
    );
  };


  runApp(
    MyApp(
      isLoggedIn: isLoggedIn,
      hasSeenOnboarding: hasSeenOnboarding,
    ),
  );
}

class MyApp extends StatefulWidget {
  final bool isLoggedIn;
  final bool hasSeenOnboarding;

  const MyApp({
    super.key,
    required this.isLoggedIn,
    required this.hasSeenOnboarding,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  bool _isUnlocked =  false;
  late bool _hasSeenOnboarding;
  late FocusNode _rootFocusNode;
  Timer? _pauseLockTimer;
  final Duration _pauseLockDelay = const Duration(seconds: 80);
   
  // Timer? _inactivityTimer;
  // final Duration _inactivityDelay = const Duration(seconds: 500);
  // DateTime _lastActivity = DateTime.now();
  DateTime _appPauseTime = DateTime.now();
  Timer? _debugTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rootFocusNode = FocusNode();
    _hasSeenOnboarding = widget.hasSeenOnboarding;
    
    if (widget.isLoggedIn) {
      _isUnlocked = false;
    } else {
      _isUnlocked = true;
    }

    // Apply saved passkey preference: if passkey lock is disabled, mark unlocked
    _applyPasskeyPreference();

    AppNotificationService.instance.onNotificationTap = _handleNotificationTap;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleLaunchNotification();
      _checkForUpdatesOnStartup();
    });

    if (kDebugMode) {
      _debugTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_pauseLockTimer != null && _pauseLockTimer!.isActive) {
          // final elapsed = DateTime.now().difference(_lastActivity);
      
          final pauseElapsed = DateTime.now().difference(_appPauseTime);
          debugPrint('[Debug] App pause timer : ${pauseElapsed.inSeconds}s');
        }
      });
    }
  }

  Future<void> _applyPasskeyPreference() async {
    try {
   final prefs = await SharedPreferences.getInstance();
      final passkeyEnabled = prefs.getBool('passkey_enabled') ?? true;
      if (!passkeyEnabled) {
        setState(() {
          _isUnlocked = true;
        });
      }
    } catch (e) {
      debugPrint('Failed to load passkey preference: $e');
    }
  }

  void _handleUnlock() {
    if (!_isUnlocked) {
      if (kDebugMode) {
        debugPrint('[Lock] Unlocking app and starting inactivity timer');
      }
      setState(() {
        _isUnlocked = true;
      });
      // _lastActivity = DateTime.now();
      // _startInactivityTimer();
    } else {
      if (kDebugMode) {
        debugPrint('[Lock] Unlock called but app already unlocked; skipping');
      }
    }
  }

  /// Check for app updates and show notification if available
  Future<void> _checkForUpdatesOnStartup() async {
    if (!widget.isLoggedIn) return; // Don't check on login screen

    // Wait a bit before checking to not block initial UI
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    try {
      final updateInfo = await UpdateService.checkForUpdates();
      if (updateInfo != null && mounted) {
        _showUpdateDialog(updateInfo);
      }
    } catch (e) {
      if (kDebugMode) print('Error checking for updates: $e');
    }
  }

  /// Show update dialog with option to download
  Future<void> _showUpdateDialog(UpdateInfo updateInfo) async {
    BuildContext? dialogContext = _navigatorKey.currentContext;
    int retries = 0;
    while (dialogContext == null && retries < 10) {
      await Future.delayed(const Duration(milliseconds: 500));
      dialogContext = _navigatorKey.currentContext;
      retries++;
    }
    if (dialogContext == null || !mounted) return;

    showDialog(
      context: dialogContext,
      barrierDismissible: false,
      builder: (context) => UpdateDialog(updateInfo: updateInfo),
    );
  }

  Future<void> _handleLaunchNotification() async {
    final payload = await AppNotificationService.instance.getLaunchPayload();
    if (payload != null) {
      _handleNotificationTap(payload);
    }
  }

  Future<void> _handleNotificationTap(String? payload) async {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    await AppNotificationService.instance.openNotification(context, payload);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // _cancelInactivityTimer();
    _pauseLockTimer?.cancel();
    _debugTimer?.cancel();
    _rootFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);
      final prefs = await SharedPreferences.getInstance();
      final passkeyEnabled = prefs.getBool('passkey_enabled') ?? true;

    if (!widget.isLoggedIn) return;

    if ((state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) && passkeyEnabled) {
      if (_isUnlocked) {
        _appPauseTime = DateTime.now();
        if (kDebugMode) {
          debugPrint(
              '[Lock] App paused/detached. Starting ${_pauseLockDelay.inMilliseconds}ms lock timer.');
        }
        _cancelPauseTimer();
        _pauseLockTimer = Timer(_pauseLockDelay, () {
          if (mounted && _isUnlocked) {
            if (kDebugMode) {
              debugPrint('[Lock] Pause-lock timer fired. Locking app.');
            }
            setState(() {
              _isUnlocked = false;
            });
          }
        });
      }
      // _cancelInactivityTimer();
    } else if (state == AppLifecycleState.resumed) {
      if (_pauseLockTimer?.isActive ?? false) {
        _pauseLockTimer!.cancel();
        if (kDebugMode) {
          debugPrint('[Lock] App resumed within delay. Lock cancelled.');
        }
      }

      // if (_isUnlocked) {
      //   _lastActivity = DateTime.now();
      //   // _resetInactivityTimer();
      // }
    }
  }

  // void _startInactivityTimer() {
  //   _cancelInactivityTimer();
  //   if (kDebugMode) {
  //     debugPrint(
  //         '[Lock] Starting inactivity timer: ${_inactivityDelay.inSeconds}s');
  //   }
  //   _inactivityTimer = Timer(_inactivityDelay, () {
  //     if (mounted && _isUnlocked) {
  //       if (kDebugMode) {
  //         debugPrint('[Lock] Inactivity timer fired. Locking app.');
  //       }
  //       setState(() {
  //         _isUnlocked = false;
  //       });
  //     }
  //   });
  // }

void _startPauseTimer() {
    _cancelPauseTimer();
    if (kDebugMode) {
      debugPrint(
          '[Lock] Starting pause timer: ${_pauseLockDelay.inSeconds}s');
    }
    _pauseLockTimer = Timer(_pauseLockDelay, () {
      if (mounted && _isUnlocked) {
        if (kDebugMode) {
          debugPrint('[Lock] Pause timer fired. Locking app.');
        }
        setState(() {
          _isUnlocked = false;
        });
      }
    });
  }

  // void _resetInactivityTimer() {
  //   if (!_isUnlocked) return;
  //   if (kDebugMode) {
  //     debugPrint('[Lock] User activity detected. Resetting timer.');
  //   }
  //   _lastActivity = DateTime.now();
  //   _startInactivityTimer();
  // }


  // void _cancelInactivityTimer() {
  //   _inactivityTimer?.cancel();
  //   _inactivityTimer = null;
  // }

  void _cancelPauseTimer() {
    if (kDebugMode && _pauseLockTimer != null) {
      debugPrint(
          '[Lock] Cancelling pause timer (active=${_pauseLockTimer!.isActive})');
    }
    _pauseLockTimer?.cancel();
    _pauseLockTimer = null;
  }
  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);
    if (!mounted) return;
    setState(() {
      _hasSeenOnboarding = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.light,
              scaffoldBackgroundColor: Color.fromARGB(255, 239, 239, 239),
              secondaryHeaderColor: Color.fromRGBO(71, 71, 71, 1),
              primaryColor: Color.fromARGB(255, 26, 54, 144),
              cardColor: const Color.fromARGB(255, 252, 252, 252),
              primaryColorDark:   Color(0xFF1E3A5F),
              snackBarTheme: SnackBarThemeData(
                backgroundColor: const Color.fromARGB(255, 206, 211, 217),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor:Color.fromARGB(255, 242, 250, 253),
                elevation: 2,
                iconTheme: IconThemeData(color: Color.fromARGB(255, 0, 0, 0)),
                titleTextStyle: TextStyle(
                  color: Color.fromARGB(255, 0, 0, 0),
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  fontFamily: 'Poppins'
                ),
              ),
              iconTheme:
                  const IconThemeData(color:  Color.fromARGB(255, 26, 54, 144)),
              colorScheme: const ColorScheme.light(
                secondary: Color.fromARGB(255, 114, 208, 237),
                tertiary: Color.fromRGBO(126, 128, 138, 1),
                primary: Color.fromARGB(255, 26, 54, 144),
                surface: Colors.white,
              ),
              textTheme: TextTheme(
                // displayLarge: TextStyle(fontSize: 57, fontWeight: FontWeight.bold),
                // displayMedium: TextStyle(fontSize: 45, fontWeight: FontWeight.bold),
                // displaySmall: TextStyle(fontSize: 36, fontWeight: FontWeight.w600),
                // headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                // headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
                // headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                titleLarge: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.normal,
                    color: Color.fromARGB(255, 26, 54, 144),
                    fontFamily: 'Roboto'),
                titleMedium: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.normal,
                    color: Color.fromARGB(255, 26, 54, 144),
                    fontFamily: 'Roboto'),
                titleSmall: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: Color.fromRGBO(0, 0, 0, 1),
                    fontFamily: 'Roboto'),
                bodyLarge: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Color.fromRGBO(84, 84, 84, 1),
                    fontFamily: 'Roboto'),
                bodyMedium: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Theme.of(context).colorScheme.secondary,
                    fontFamily: 'Roboto'),
                bodySmall: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w100,
                    color: Colors.black,
                    fontFamily: 'Roboto'),
                labelLarge: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: Color.fromRGBO(84, 84, 84, 1),
                    fontFamily: 'Roboto'),
                labelMedium:
                    TextStyle(fontSize: 12, fontWeight: FontWeight.w500,fontFamily: 'Roboto'),
                labelSmall:
                    TextStyle(fontSize: 11, fontWeight: FontWeight.w500,fontFamily: 'Roboto'),
              ),
            ),
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color.fromARGB(255, 16, 16, 16),
              secondaryHeaderColor: Color.fromRGBO(121, 121, 121, 1),
              primaryColor: Color(0xFF006fc0),
              primaryColorDark:  Color.fromARGB(83, 0, 68, 116),
              cardColor: const Color(0xFF1C1C1E),
              snackBarTheme: SnackBarThemeData(
                backgroundColor: const Color.fromARGB(255, 33, 33, 33),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color.fromARGB(255, 18, 18, 18),
                elevation: 2,
                iconTheme:
                    IconThemeData(color: Color.fromARGB(255, 224, 224, 224)),
                titleTextStyle: TextStyle(
                  color: Color.fromARGB(255, 255, 255, 255),
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  fontFamily: 'Poppins',
                ),
              ),
               
              iconTheme: const IconThemeData(
                  color: Color.fromARGB(255, 239, 239, 239)),
              colorScheme: const ColorScheme.dark(
                primary: Colors.white,
                secondary: Color.fromARGB(255, 141, 222, 251),
                tertiary: Color.fromRGBO(164, 166, 175, 1),
                surface: Color.fromARGB(255, 0, 0, 0),
              ),
              textTheme: TextTheme(
                // displayLarge: TextStyle(fontSize: 57, fontWeight: FontWeight.bold),
                // displayMedium: TextStyle(fontSize: 45, fontWeight: FontWeight.bold),
                // displaySmall: TextStyle(fontSize: 36, fontWeight: FontWeight.w600),
                // headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                // headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
                // headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                titleLarge: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.normal,
                    color: Color(0xFF006fc0),
                    fontFamily: 'Roboto'),
                titleMedium: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.normal,
                    color: Color(0xFF006fc0),
                    fontFamily: 'Roboto'),
                titleSmall: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: Color.fromRGBO(242, 244, 244, 1),
                    fontFamily: 'Roboto'),
                bodyLarge: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: Color.fromRGBO(126, 126, 126, 1),
                    fontFamily: 'Roboto'),
                bodyMedium: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Color.fromRGBO(142, 142, 142, 1),
                    fontFamily: 'Roboto'),
                bodySmall: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w100,
                    color: Color.fromRGBO(244, 244, 244, 1),
                    fontFamily: 'Roboto'),
                labelLarge: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: Color.fromRGBO(106, 106, 106, 1),
                    fontFamily: 'Roboto'),
                labelMedium:
                    TextStyle(fontSize: 12, fontWeight: FontWeight.w500, fontFamily: 'Roboto'),
                labelSmall:
                    TextStyle(fontSize: 11, fontWeight: FontWeight.w500, fontFamily: 'Roboto' ),
              ),
            ),
            themeMode:
                themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) {
              return ConnectionListener(
                child: Listener(
                  // onPointerDown: (_) => _resetInactivityTimer(),
                  child: RawKeyboardListener(
                    focusNode: _rootFocusNode,
                    autofocus: true,
                    onKey: (event) {
                      if (event is RawKeyDownEvent &&
                          event.logicalKey.keyLabel == 'Escape') {
                        FocusScope.of(context).unfocus();
                        ScaffoldMessenger.of(context).clearSnackBars();
                      }
                    },
                    child: Stack(
                      children: [
                        child ?? const SizedBox.shrink(),
                        if (widget.isLoggedIn && !_isUnlocked)
                          PasskeyLock(onUnlock: _handleUnlock),
                      ],
                    ),
                  ),
                ),
              );
            },
            home: Builder(
              builder: (context) {
                return WillPopScope(
                  onWillPop: () async {
                    // Use the Builder's context (inside MaterialApp) so showDialog can find a Navigator
                    return await _confirmExit(context);
                  },
                  child:widget.isLoggedIn
                          ? Stack(
                              children: [
                                const ResponsiveHome(),
                              ],
                            )
                          : const LogIn(),
                );
              },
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
      create: (_) => NavProvider(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 1024) {
            return Row(
              children: [
                Material(
                 child: DesktopSidebar(),
                ),
                Expanded(
                  child: Consumer<NavProvider>(
                    builder: (context, navProvider, child) {
                      switch (navProvider.currentIndex) {
                        case 4:
                          return SingleGroup();
                        case 5:
                          return MultipleGroup();
                        case 6:
                          return AddVoucher();
                        case 7:
                          return VoucherDesktopScreen();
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
                        case 22:
                          return const Notifications();
                        case 13:
                          return Profile();
                        case 14:
                          return SettingsScreen(); 
                        case 15:
                          return ManageAccountsPage();
                        case 16:
                          return AddVoucher(voucherType: 'Sales');
                        case 17:
                          return AddVoucher(voucherType: 'Receipt');
                        case 18:
                          return AddVoucher(voucherType: 'Payment');
                        case 19:
                          return AddVoucher(voucherType: 'Purchase');
                        case 20:
                          return AddVoucher(voucherType: 'Credit Note');
                        case 21:
                          return AddVoucher(voucherType: 'Debit Note');
                        default:
                          return VoucherDesktopScreen();
                      }
                    },
                  ),
                ),
              ],
            );
          } else {
            return Home();
          }
        },
      ),
    );
  }
}
