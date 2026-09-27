import 'dart:async';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:e_akshar/services/biometric_helper.dart';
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
  bool _speechEnabled = false;
  bool _passkeyEnabled = true;
  final BiometricHelper _biometricHelper = BiometricHelper();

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
      _speechEnabled = prefs.getBool('speech_notifications_enabled') ?? false;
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
    if (value == _passkeyEnabled) {
      return;
    }

    if (!value) {
      bool didAuthenticate = false;
      final canUseBiometric = await _biometricHelper.isBiometricAvailable();

      if (canUseBiometric) {
        didAuthenticate = await _biometricHelper.authenticateUser(
          reason: 'Authenticate to disable app lock',
        );
      }

      if (!didAuthenticate) {
        final prefs = await SharedPreferences.getInstance();
        final currentStoredPasskey = prefs.getString('appPasskey') ?? '';

        if (currentStoredPasskey.isNotEmpty) {
          final passkey = await _showPasskeyDialog(
            title: 'Disable App Lock',
            hint: 'Enter your current passkey to disable',
          );
          if (passkey == null || !mounted) return;
          if (passkey != currentStoredPasskey) {
            CustomSnackBar.show(
              context,
              message: 'Incorrect passkey.',
              type: SnackBarType.error,
            );
            return;
          }
        } else if (canUseBiometric) {
          if (!mounted) return;
          return;
        }
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('passkey_enabled', value);
    if (!mounted) return;
    setState(() => _passkeyEnabled = value);
  }

  Future<String?> _showPasskeyDialog({
    required String title,
    required String hint,
    String? initialValue,
  }) async {
    final controller = TextEditingController(text: initialValue ?? '');
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(
              hintText: hint,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _changePasskey() async {
    final prefs = await SharedPreferences.getInstance();
    final currentStoredPasskey = prefs.getString('appPasskey') ?? '';

    if (currentStoredPasskey.isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'No passkey is currently set. Set one from the lock screen first.',
        type: SnackBarType.warning,
      );
      return;
    }

    bool biometricVerified = false;
    final canUseBiometric = await _biometricHelper.isBiometricAvailable();
    if (canUseBiometric) {
      biometricVerified = await _biometricHelper.authenticateUser(
        reason: 'Verify your identity to change your passkey',
      );
    }

    if (!biometricVerified) {
      final currentPasskey = await _showPasskeyDialog(
        title: 'Current passkey',
        hint: 'Enter your current passkey',
      );

      if (currentPasskey == null || !mounted) return;

      if (currentPasskey.length < 4 || currentPasskey != currentStoredPasskey) {
        CustomSnackBar.show(
          context,
          message: 'Current passkey is incorrect.',
          type: SnackBarType.error,
        );
        return;
      }
    }

    final newPasskey = await _showPasskeyDialog(
      title: 'New passkey',
      hint: 'Enter a new passkey (min 4 characters)',
    );

    if (newPasskey == null || !mounted) return;

    if (newPasskey.length < 4) {
      CustomSnackBar.show(
        context,
        message: 'Passkey must be at least 4 characters long.',
        type: SnackBarType.warning,
      );
      return;
    }

    final confirmPasskey = await _showPasskeyDialog(
      title: 'Confirm new passkey',
      hint: 'Re-enter the new passkey',
    );

    if (confirmPasskey == null || !mounted) return;

    if (newPasskey != confirmPasskey) {
      CustomSnackBar.show(
        context,
        message: 'New passkey and confirmation do not match.',
        type: SnackBarType.error,
      );
      return;
    }

    await prefs.setString('appPasskey', newPasskey.trim());

    if (!mounted) return;
    CustomSnackBar.show(
      context,
      message: 'Passkey updated successfully.',
      type: SnackBarType.success,
    );
  }

  Future<void> _checkForUpdates() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: JumpingDotsLoader(),
      ),
    );

    try {
      final updateInfo = await UpdateService.checkForUpdates().timeout(
        const Duration(seconds: 12),
        onTimeout: () => throw TimeoutException('Update check timed out. Please check connection.'),
      );

      if (!mounted) return;
      Navigator.of(context).pop();

      if (updateInfo != null) {
        showDialog(
          context: context,
          barrierDismissible: true,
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
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
                      decoration: BoxDecoration(
                      color: Theme.of(context).cardColor.withAlpha(150),
                      borderRadius: BorderRadius.circular(25),
                    ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal:15,vertical:20),
                decoration: BoxDecoration(
                 
                   border: Border(bottom: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.1),),
          ),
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
                            // showDialog(
                            //   context: context,
                            //   builder: (context) => AlertDialog(
                            //     title: Text('Dark Mode Recommended'),
                            //     content: Text('Keep Dark Mode on for a better experience!'),
                            //     actions: [
                            //       TextButton(
                            //         onPressed: () => Navigator.of(context).pop(),
                            //         child: Text('OK'),
                            //       ),
                            //     ],
                            //   ),
                            // );
                         Provider.of<ThemeProvider>(context, listen: false).setDarkMode(false);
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
                padding: const EdgeInsets.symmetric(horizontal:15,vertical:20),
                decoration: BoxDecoration(
                 
                   border: Border(bottom: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.1),),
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

                padding: const EdgeInsets.symmetric(horizontal:15,vertical:20),
                decoration: BoxDecoration(
                   
                   border: Border(bottom: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.1),),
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
                padding: const EdgeInsets.symmetric(horizontal:15,vertical:20),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                    ),
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _changePasskey,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Change Passkey',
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
                              'Verify with biometrics and your current passkey',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color
                                    ?.withAlpha(100),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.lock_reset_rounded),
                        onPressed: _changePasskey,
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: _checkForUpdates,
                child:
              Container(
                padding: const EdgeInsets.symmetric(horizontal:15,vertical:20),
                decoration: BoxDecoration(
               
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Check for Updates',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color),
                      ),),
                    IconButton(
                      icon: const Icon(Icons.update),
                      onPressed: _checkForUpdates,
                    ),  
            ],),),),
            
             
            ],
          ),
        ),
      ),
    );
  }
}
