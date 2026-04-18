import 'package:flutter/material.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:e_akshar/widget/update_dialog.dart';
import 'package:e_akshar/widget/snackbar.dart';

class SettingsScreen extends StatefulWidget {
    final VoidCallback? onBack;
  const SettingsScreen({super.key,this.onBack});


  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  bool _isEnabled = false; // in your State class
  final bool _isAllowed = false; // in your State class
  final bool _isMasked = false; // in your State class

  @override
  void initState() {
    super.initState();
    _loadBiometricPref();
  }

  Future<void> _loadBiometricPref() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isEnabled = prefs.getBool('biometric_enabled') ?? false;
    });
  }

  Future<void> _updateBiometricPref(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', value);
    setState(() => _isEnabled = value);
  }

  /// Check for app updates manually
  Future<void> _checkForUpdates() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final updateInfo = await UpdateService.checkForUpdates();
      if (!mounted) return;
      Navigator.of(context).pop(); // Close loading dialog

      if (updateInfo != null) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => UpdateDialog(updateInfo: updateInfo),
        );
      } else {
         CustomSnackBar.show(
          context,
          message: 'Your App is Up to Date!',
          type: SnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop(); // Close loading dialog
          CustomSnackBar.show(
          context,
          message: 'Update check failed: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Settings", style: AppWidget.boldTextFieldStyle(context: context)),
        leading: widget.onBack != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: widget.onBack,
              )
            : null,
      ),
      body: SingleChildScrollView(
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            
          ),
          child: Column(
            children: [
              // Container(
              //   margin: const EdgeInsets.symmetric(
              //     horizontal: 20.0,
              //     vertical: 10.0,
              //   ),
              //   padding: const EdgeInsets.all(16.0),
              //   decoration: BoxDecoration(
              //     color: Theme.of(context).cardColor,
              //     borderRadius: BorderRadius.circular(12.0),
              //     boxShadow: [
              //       BoxShadow(
              //         color: Colors.grey.withAlpha(25),
              //         spreadRadius: 3,
              //         blurRadius: 8,
              //       ),
              //     ],
              //   ),
              //   child: Column(
              //     children: [
              //       Row(
              //         mainAxisAlignment: MainAxisAlignment.start,
              //         children: [
              //           const SizedBox(width: 10.0, height: 20.0),
              //           Expanded(
              //             child: Text(
              //               'Dark Theme',
              //               style: AppWidget.settingTextFieldStyle(context: context),
              //             ),
              //           ),
              //           Container(
              //             margin: const EdgeInsets.only(left: 140.0),
              //             child: Transform.scale(
              //               scale: 0.7,
              //               child: Consumer<ThemeProvider>(
              //                 builder: (context, themeProvider, _) {
              //                   return Switch(
              //                     value: themeProvider.isDarkMode,
              //                     activeThumbColor: const Color.fromARGB(
              //                       255,
              //                       141,
              //                       198,
              //                       251,
              //                     ),
              //                     onChanged: (value) {
              //                       themeProvider.setDarkMode(value);
              //                     },
              //                   );
              //                 },
              //               ),
              //             ),
              //           ),
              //         ],
              //       ),
              //     ],
              //   ),
              // ),
              // Container(
              //   margin: const EdgeInsets.symmetric(
              //     horizontal: 20.0,
              //     vertical: 0.0,
              //   ),
              //   padding: const EdgeInsets.all(16.0),
              //   decoration: BoxDecoration(
              //     color: Theme.of(context).cardColor,
              //     borderRadius: BorderRadius.circular(12.0),
              //     boxShadow: [
              //       BoxShadow(
              //         color: Colors.grey.withAlpha(25),
              //         spreadRadius: 3,
              //         blurRadius: 8,
              //       ),
              //     ],
              //   ),
              //   child: Column(
              //     children: [
              //       Row(
              //         mainAxisAlignment: MainAxisAlignment.start,
              //         children: [
              //           const SizedBox(width: 10.0, height: 10.0),
              //           Container(
              //             child: Text(
              //               'Notifications',
              //               style: AppWidget.settingTextFieldStyle(context: context),
              //             ),
              //           ),
              //           Container(
              //             margin: const EdgeInsets.only(left: 140.0),

              //             child: Transform.scale(
              //               scale: 0.7,
              //               child: Switch(
              //                 value: _isAllowed,
              //                 activeThumbColor: const Color.fromARGB(
              //                   255,
              //                   141,
              //                   198,
              //                   251,
              //                 ), // thumb
              //                 onChanged: (value) {
              //                   setState(() => _isAllowed = value);
              //                 },
              //               ),
              //             ),
              //           ),
              //         ],
              //       ),
              //     ],
              //   ),
              // ),
              // Container(
              //   margin: const EdgeInsets.symmetric(
              //     horizontal: 20.0,
              //     vertical: 10.0,
              //   ),
              //   padding: const EdgeInsets.all(16.0),
              //   decoration: BoxDecoration(
              //     color: Theme.of(context).cardColor,
              //     borderRadius: BorderRadius.circular(12.0),
              //     boxShadow: [
              //       BoxShadow(
              //         color: Colors.grey.withAlpha(25),
              //         spreadRadius: 3,
              //         blurRadius: 8,
              //       ),
              //     ],
              //   ),
              //   child: Column(
              //     children: [
              //       Row(
              //         mainAxisAlignment: MainAxisAlignment.start,
              //         children: [
              //           const SizedBox(width: 10.0, height: 20.0),

              //           Text(
              //             'Font Size',
              //             style: AppWidget.settingTextFieldStyle(context: context),
              //           ),
              //         ],
              //       ),
              //     ],
              //   ),
              // ),
              // const SizedBox(height: 30.0),
              // Container(
              //   margin: const EdgeInsets.only(left: 40.0),
              //   child: Row(
              //     mainAxisAlignment: MainAxisAlignment.start,

              //     children: [
              //       Text(
              //         'Security & Privacy',
              //         style: AppWidget.boldTextFieldStyle(context: context),
              //         textAlign: TextAlign.left,
              //       ),
              //     ],
              //   ),
              // ),
              // Container(
              //   margin: const EdgeInsets.symmetric(
              //     horizontal: 20.0,
              //     vertical: 10.0,
              //   ),
              //   padding: const EdgeInsets.all(16.0),
              //   decoration: BoxDecoration(
              //     color: Theme.of(context).cardColor,
              //     borderRadius: BorderRadius.circular(12.0),
              //     boxShadow: [
              //       BoxShadow(
              //         color: Colors.grey.withAlpha(25),
              //         spreadRadius: 3,
              //         blurRadius: 8,
              //       ),
              //     ],
              //   ),
              //   child: Column(
              //     children: [
              //       Row(
              //         mainAxisAlignment: MainAxisAlignment.start,
              //         children: [
              //           const SizedBox(width: 10.0, height: 8.0),
              //           Container(
              //             child: Text(
              //               'Biometric Authentication',
              //               style: AppWidget.settingTextFieldStyle(context: context),
              //             ),
              //           ),

              //           Container(
              //             margin: const EdgeInsets.only(left: 40.0),

              //             child: Transform.scale(
              //               scale: 0.7,
              //               child: Switch(
              //                 value: _isEnabled,
              //                 activeThumbColor: const Color.fromARGB(
              //                   255,
              //                   141,
              //                   198,
              //                   251,
              //                 ), // thumb
              //                 onChanged: (v) async {
              //                   // Optionally ask for one-time auth here before enabling
              //                   await _updateBiometricPref(v);
              //                 },
              //               ),
              //             ),
              //           ),
              //         ],
              //       ),
              //       Row(
              //         children: [
              //           const SizedBox(width: 10.0, height: 2.0),
              //           Container(
              //             child: Text(
              //               'Fingerprint | Face',
              //               style: AppWidget.settingsubTextFieldStyle(context: context),
              //             ),
              //           ),
              //         ],
              //       ),
              //     ],
              //   ),
              // ),

              // Container(
              //   margin: const EdgeInsets.symmetric(
              //     horizontal: 20.0,
              //     vertical: 0.0,
              //   ),
              //   padding: const EdgeInsets.all(16.0),
              //   decoration: BoxDecoration(
              //     color: Theme.of(context).cardColor,
              //     borderRadius: BorderRadius.circular(12.0),
              //     boxShadow: [
              //       BoxShadow(
              //         color: Colors.grey.withAlpha(25),
              //         spreadRadius: 3,
              //         blurRadius: 8,
              //       ),
              //     ],
              //   ),
              //   child: Column(
              //     children: [
              //       Row(
              //         mainAxisAlignment: MainAxisAlignment.start,
              //         children: [
              //           const SizedBox(width: 10.0, height: 8.0),
              //           Container(
              //             child: Text(
              //               'Keep Amount Masked',
              //               style: AppWidget.settingTextFieldStyle(context: context),
              //             ),
              //           ),

              //           Container(
              //             margin: const EdgeInsets.only(left: 60.0),

              //             child: Transform.scale(
              //               scale: 0.7,
              //               child: Switch(
              //                 value: _isMasked,
              //                 activeThumbColor: const Color.fromARGB(
              //                   255,
              //                   141,
              //                   198,
              //                   251,
              //                 ), // thumb
              //                 onChanged: (value) {
              //                   setState(() => _isMasked = value);
              //                 },
              //               ),
              //             ),
              //           ),
              //         ],
              //       ),
              //       Row(
              //         children: [
              //           const SizedBox(width: 10.0, height: 2.0),
              //           Container(
              //             child: Text(
              //               'Recommendrd to hide money ammount',
              //               style: AppWidget.settingsubTextFieldStyle(context: context),
              //             ),
              //           ),
              //         ],
              //       ),
              //     ],
              //   ),
              // ),
              const SizedBox(height:30),

              Container(
                margin: const EdgeInsets.only(left: 40.0, top: 20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      'About & Updates',
                      style: AppWidget.boldTextFieldStyle(context: context),
                      textAlign: TextAlign.left,
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 10.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _checkForUpdates,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Check for Updates',
                                style: AppWidget.settingTextFieldStyle(
                                  context: context,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Download and install the latest version',
                                style: AppWidget.settingsubTextFieldStyle(
                                  context: context,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.update,
                          color: Theme.of(context).primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            //   Container(
            //     margin: const EdgeInsets.symmetric(
            //       horizontal: 20.0,
            //       vertical: 30.0,
            //     ),
            //     padding: const EdgeInsets.all(16.0),
            //     decoration: BoxDecoration(
            //       color: const Color.fromARGB(0, 255, 255, 255),
            //       borderRadius: BorderRadius.circular(12.0),
            //       boxShadow: [
            //         BoxShadow(
            //           color: Colors.grey.withAlpha(25),
            //           spreadRadius: 3,
            //           blurRadius: 8,
            //         ),
            //       ],
            //     ),
            //   ),
            ],
          ),
        ),
      ),
    );
  }
}
