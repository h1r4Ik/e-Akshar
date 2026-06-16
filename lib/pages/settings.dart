import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:e_akshar/widget/update_dialog.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/providers/theme_provider.dart';
import 'package:iconsax/iconsax.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
class SettingsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const SettingsScreen({super.key, this.onBack});

  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  bool _speechEnabled = true;
  bool _passkeyEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSpeechPref();
    _loadPasskeyPref();
  }

  Future<void> _loadSpeechPref() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _speechEnabled = prefs.getBool('speech_notifications_enabled') ?? true;
    });
  }

  Future<void> _updateSpeechPref(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('speech_notifications_enabled', value);
    // Inform the notification service
    await AppNotificationService.instance.setSpeechEnabled(value);
    if (!mounted) return;
    setState(() => _speechEnabled = value);
  }

  Future<void> _loadPasskeyPref() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _passkeyEnabled = prefs.getBool('passkey_enabled') ?? true;
    });
  }

  Future<void> _updatePasskeyPref(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('passkey_enabled', value);
    if (!mounted) return;
    setState(() => _passkeyEnabled = value);
  }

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
      Navigator.of(context).pop();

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
      if (!mounted) return;
      Navigator.of(context).pop();
      CustomSnackBar.show(
        context,
        message: 'Update check failed: $e',
        type: SnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = Provider.of<ThemeProvider>(context).isDarkMode;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          "Settings",
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
        ),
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
              Container(
                margin: const EdgeInsets.only(left: 20,right: 20, top: 20.0),
                padding: const EdgeInsets.all(12.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withAlpha(150),
                  borderRadius: BorderRadius.circular(12.0),
                   border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
                  // boxShadow: [
                  //   BoxShadow(
                  //     color: Colors.grey.withAlpha(25),
                  //     spreadRadius: 3,
                  //     blurRadius: 8,
                  //   ),
                  // ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Change Theme',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color),
                      ),
                    ),
                  Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            Provider.of<ThemeProvider>(context, listen: false).setDarkMode(true);
                          },
                          child:
                       Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
                        decoration: BoxDecoration(
                          color: darkMode ? Theme.of(context).colorScheme.secondary.withAlpha(30) :Theme.of(context).secondaryHeaderColor.withAlpha(40),
                          borderRadius:BorderRadius.only(
                            topLeft: Radius.circular(28.0),
                            bottomLeft: Radius.circular(28.0),
                          ),
                          border: Border.all(
                            color: darkMode ? Theme.of(context).colorScheme.secondary.withAlpha(200) : Colors.transparent,
                            width: darkMode ?1:0,
                          ),
                          boxShadow: [
                            darkMode ?
                            BoxShadow(
                              color:  Theme.of(context).colorScheme.secondary.withAlpha(40) ,
                              spreadRadius: 3,
                              blurRadius: 8,
                            ): BoxShadow(
                              color: Colors.transparent,
                             
                            ),
                          ],
                        ),
                        child: FaIcon(
                          FontAwesomeIcons.moon,
                          color: darkMode ? Theme.of(context).colorScheme.secondary : Theme.of(context).textTheme.bodySmall?.color?.withAlpha(150),
                          size: 15,
                        ),),),
                        GestureDetector(
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text('Dark Mode Recommended'),
                                content: Text('Keep Dark Mode on for a better experience!'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(),
                                    child: Text('OK'),
                                  ),
                                ],
                              ),
                            );
                            // Provider.of<ThemeProvider>(context, listen: false).setDarkMode(false);
                          },
                          child:
                       Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
                        decoration: BoxDecoration(
                          color: darkMode ? Theme.of(context).secondaryHeaderColor.withAlpha(80) : Theme.of(context).colorScheme.secondary.withAlpha(150),
                          borderRadius:BorderRadius.only(
                            topRight: Radius.circular(28.0),
                            bottomRight: Radius.circular(28.0),
                          ),
                            border: Border.all(
                            color: !darkMode ? Theme.of(context).colorScheme.secondary.withAlpha(200) : Colors.transparent,
                            width: !darkMode ?1:0,
                          ),
                          boxShadow: [
                            !darkMode ?
                            BoxShadow(
                              color:  Theme.of(context).colorScheme.secondary.withAlpha(40) ,
                              spreadRadius: 3,
                              blurRadius: 8,
                            ): BoxShadow(
                              color: Colors.transparent,
                             
                            ),
                          ],
                        ),
                       child:Icon(
                          Iconsax.sun_1,
                          color: !darkMode ? Theme.of(context).iconTheme.color : Theme.of(context).textTheme.bodySmall?.color?.withAlpha(150),
                          size: 17,
                       ),),),
                      ],
                    )
                  
                  ],
                ),
              ),
              // Spoken notifications toggle
              Container(
                               margin: const EdgeInsets.only(left: 20,right: 20, top: 20.0),
                padding: const EdgeInsets.all(15.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withAlpha(150),
                  borderRadius: BorderRadius.circular(12.0),
                   border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
                ),
                child: Row(
                  children: [
                     Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Text(
                        'Voice Notifications',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color),
                      ),
                      const SizedBox(height: 4),
                              Text(
                                'Enable voice notifications for receipt creation',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color?.withAlpha(100)),
                              )],),
                    ),
                   Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: _speechEnabled,
                        activeThumbColor:
                           Theme.of(context).colorScheme.secondary,
                        onChanged: (v) => _updateSpeechPref(v),
                      ),
                    ),
                  
                  ],
                ),
              ),
              // Passkey lock toggle
              Container(
                                              margin: const EdgeInsets.only(left: 20,right: 20, top: 20.0),

                padding: const EdgeInsets.all(15.0),
                decoration: BoxDecoration(
                 color: Theme.of(context).cardColor.withAlpha(150),
                  borderRadius: BorderRadius.circular(12.0),
                   border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Text(
                        'App lock',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color),
                      ),
                      const SizedBox(height: 4),
                              Text(
                                'Enable biometrics for security',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color?.withAlpha(100)),
                              )],),
                    ),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: _passkeyEnabled,
                        activeThumbColor:
                                                     Theme.of(context).colorScheme.secondary,

                        onChanged: (v) => _updatePasskeyPref(v),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                padding: const EdgeInsets.all(15.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withAlpha(150),
                  borderRadius: BorderRadius.circular(12.0),
                   border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.1),
          ),
                  // boxShadow: [
                  //   BoxShadow(
                  //     color: Colors.grey.withAlpha(25),
                  //     spreadRadius: 3,
                  //     blurRadius: 8,
                  //   ),
                  // ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12.0),
                    onTap: _checkForUpdates,
                    child: Row(
                     
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Check for Updates',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.color),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Download and install the latest version',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color?.withAlpha(100)),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Iconsax.clock,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
