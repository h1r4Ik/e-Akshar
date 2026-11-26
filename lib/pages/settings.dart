import 'dart:async';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/services/update_service.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:e_akshar/services/biometric_helper.dart';
import 'package:e_akshar/widget/update_dialog.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/providers/theme_provider.dart';
import 'package:e_akshar/providers/nav_provider.dart';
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
  UpdateChannel _updateChannel = UpdateChannel.stable;
  final BiometricHelper _biometricHelper = BiometricHelper();

  @override
  void initState() {
    super.initState();
    _loadSpeechPref();
    _loadPasskeyPref();
    _loadUpdateChannel();
  }

  Future<void> _loadUpdateChannel() async {
    final channel = await UpdateService.getUpdateChannel();
    if (mounted) setState(() => _updateChannel = channel);
  }

  Future<void> _setUpdateChannel(UpdateChannel channel) async {
    await UpdateService.setUpdateChannel(channel);
    if (mounted) setState(() => _updateChannel = channel);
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
          final controller = TextEditingController();
          final passkey = await showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text('Disable App Lock'),
                content: TextField(
                  controller: controller,
                  autofocus: true,
                  obscureText: true,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    hintText: 'Enter 4-digit passkey to disable',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  onSubmitted: (val) =>
                      Navigator.pop(dialogContext, val.trim()),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, controller.text.trim()),
                    child: const Text('Disable'),
                  ),
                ],
              );
            },
          );
          controller.dispose();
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

  Future<void> _changePasskey() async {
    final prefs = await SharedPreferences.getInstance();
    final currentStoredPasskey = prefs.getString('appPasskey') ?? '';

    bool biometricVerified = false;
    if (currentStoredPasskey.isNotEmpty) {
      final canUseBiometric = await _biometricHelper.isBiometricAvailable();
      if (canUseBiometric) {
        biometricVerified = await _biometricHelper.authenticateUser(
          reason: 'Verify identity to change passkey',
        );
      }
    }

    final requiresCurrent =
        currentStoredPasskey.isNotEmpty && !biometricVerified;

    if (!mounted) return;

    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    final isConfirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
              currentStoredPasskey.isEmpty ? 'Set Passkey' : 'Change Passkey'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (requiresCurrent)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: TextField(
                      controller: currentController,
                      autofocus: true,
                      obscureText: true,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Current Passkey (4 digits)',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: TextField(
                    controller: newController,
                    autofocus: !requiresCurrent,
                    obscureText: true,
                    maxLength: 4,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'New Passkey (4 digits)',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                ),
                TextField(
                  controller: confirmController,
                  obscureText: true,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Passkey',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    final currentVal = currentController.text.trim();
    final newVal = newController.text.trim();
    final confirmVal = confirmController.text.trim();

    currentController.dispose();
    newController.dispose();
    confirmController.dispose();

    if (isConfirmed != true || !mounted) return;

    if (requiresCurrent && currentVal != currentStoredPasskey) {
      CustomSnackBar.show(
        context,
        message: 'Current passkey is incorrect.',
        type: SnackBarType.error,
      );
      return;
    }

    if (newVal.length != 4) {
      CustomSnackBar.show(
        context,
        message: 'New passkey must be exactly 4 digits.',
        type: SnackBarType.warning,
      );
      return;
    }

    if (newVal != confirmVal) {
      CustomSnackBar.show(
        context,
        message: 'New passkey and confirmation do not match.',
        type: SnackBarType.error,
      );
      return;
    }

    await prefs.setString('appPasskey', newVal);

    if (!mounted) return;
    CustomSnackBar.show(
      context,
      message: 'Passkey saved successfully.',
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
      final updateInfo = await UpdateService.checkForUpdates(
        channel: _updateChannel,
      ).timeout(
        const Duration(seconds: 12),
        onTimeout: () => throw TimeoutException(
            'Update check timed out. Please check connection.'),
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
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color:
                          Theme.of(context).dividerColor.withValues(alpha: 0.1),
                    ),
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
                            Provider.of<ThemeProvider>(context, listen: false)
                                .setDarkMode(true);
                            CustomSnackBar.show(
                              context,
                              message: 'Dark Mode Enabled',
                              type: SnackBarType.success,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10.0, vertical: 10.0),
                            decoration: BoxDecoration(
                              color: darkMode
                                  ? Theme.of(context)
                                      .colorScheme
                                      .secondary
                                      .withAlpha(30)
                                  : Theme.of(context)
                                      .secondaryHeaderColor
                                      .withAlpha(40),
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(28.0),
                                bottomLeft: Radius.circular(28.0),
                              ),
                              border: Border.all(
                                color: darkMode
                                    ? Theme.of(context)
                                        .colorScheme
                                        .secondary
                                        .withAlpha(200)
                                    : Colors.transparent,
                                width: darkMode ? 1 : 0,
                              ),
                              boxShadow: [
                                darkMode
                                    ? BoxShadow(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .secondary
                                            .withAlpha(40),
                                        spreadRadius: 3,
                                        blurRadius: 8,
                                      )
                                    : BoxShadow(
                                        color: Colors.transparent,
                                      ),
                              ],
                            ),
                            child: FaIcon(
                              FontAwesomeIcons.moon,
                              color: darkMode
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.color
                                      ?.withAlpha(150),
                              size: 15,
                            ),
                          ),
                        ),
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
                            CustomSnackBar.show(
                              context,
                              message: 'Light Mode Enabled',
                              type: SnackBarType.success,
                            );
                            Provider.of<ThemeProvider>(context, listen: false)
                                .setDarkMode(false);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10.0, vertical: 10.0),
                            decoration: BoxDecoration(
                              color: darkMode
                                  ? Theme.of(context)
                                      .secondaryHeaderColor
                                      .withAlpha(80)
                                  : Theme.of(context)
                                      .colorScheme
                                      .secondary
                                      .withAlpha(150),
                              borderRadius: BorderRadius.only(
                                topRight: Radius.circular(28.0),
                                bottomRight: Radius.circular(28.0),
                              ),
                              border: Border.all(
                                color: !darkMode
                                    ? Theme.of(context)
                                        .colorScheme
                                        .secondary
                                        .withAlpha(200)
                                    : Colors.transparent,
                                width: !darkMode ? 1 : 0,
                              ),
                              boxShadow: [
                                !darkMode
                                    ? BoxShadow(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .secondary
                                            .withAlpha(40),
                                        spreadRadius: 3,
                                        blurRadius: 8,
                                      )
                                    : BoxShadow(
                                        color: Colors.transparent,
                                      ),
                              ],
                            ),
                            child: Icon(
                              Iconsax.sun_1,
                              color: !darkMode
                                  ? Theme.of(context).iconTheme.color
                                  : Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.color
                                      ?.withAlpha(150),
                              size: 17,
                            ),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
              // Spoken notifications toggle
              //     Container(
              //       padding: const EdgeInsets.symmetric(horizontal:15,vertical:20),
              //       decoration: BoxDecoration(

              //          border: Border(bottom: BorderSide(
              //   color: Theme.of(context).dividerColor.withValues(alpha: 0.1),),
              // ),
              //       ),
              //       child: Row(
              //         children: [
              //            Expanded(

              //             child: Column(
              //               crossAxisAlignment: CrossAxisAlignment.start,
              //               children: [
              //               Text(
              //               'Voice Notifications',
              //               style: Theme.of(context)
              //                   .textTheme
              //                   .titleMedium
              //                   ?.copyWith(
              //                       color: Theme.of(context)
              //                           .textTheme
              //                           .bodySmall
              //                           ?.color),
              //             ),
              //             const SizedBox(height: 4),
              //                     Text(
              //                       'Enable voice notifications for receipt creation',
              //                       style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color?.withAlpha(100)),
              //                     )],),
              //           ),
              //          Transform.scale(
              //             scale: 0.8,
              //             child: Switch(
              //               value: _speechEnabled,
              //               activeThumbColor:
              //                  Theme.of(context).colorScheme.secondary,
              //               onChanged: (v) => _updateSpeechPref(v),
              //             ),
              //           ),

              //         ],
              //       ),
              //     ),
              // Passkey lock toggle
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color:
                          Theme.of(context).dividerColor.withValues(alpha: 0.1),
                    ),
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
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.color
                                        ?.withAlpha(100)),
                          )
                        ],
                      ),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color:
                          Theme.of(context).dividerColor.withValues(alpha: 0.1),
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
                              'Set a new passkey for unlock method',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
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
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: _checkForUpdates,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
                  decoration: BoxDecoration(),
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
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.update),
                        onPressed: _checkForUpdates,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Update Channel',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color,
                            ),
                      ),
                    ),
                    DropdownButton<UpdateChannel>(
                      value: _updateChannel,
                      onChanged: (channel) {
                        if (channel != null) _setUpdateChannel(channel);
                      },
                      items: UpdateChannel.values
                          .map((channel) => DropdownMenuItem(
                                value: channel,
                                child: Text(channel.label),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
              // Keyboard Shortcuts row — desktop only
              if (MediaQuery.of(context).size.width >= 1024)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Theme.of(context)
                            .dividerColor
                            .withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      // Navigate to shortcuts screen via NavProvider
                      try {
                        final navProvider =
                            Provider.of<NavProvider>(context, listen: false);
                        navProvider.setIndex(15);
                      } catch (_) {
                        // NavProvider not available (mobile context) — no-op
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Keyboard Shortcuts',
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
                                'View and customize keyboard shortcuts (F1)',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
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
                        Icon(
                          Iconsax.keyboard,
                          color: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.color
                              ?.withAlpha(120),
                        ),
                      ],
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
