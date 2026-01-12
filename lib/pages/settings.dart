import 'package:flutter/material.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _Settingstate();
}

class _Settingstate extends State<Settings> {
  bool _isEnabled = false; // in your State class
  bool _isAllowed = false; // in your State class
  bool _isMasked = false; // in your State class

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Settings", style: AppWidget.boldTextFieldStyle()),
      ),
      body: SingleChildScrollView(
        child: Container(
          
          decoration: const BoxDecoration(
            color: Color(0xFFf9fdff),
            image: DecorationImage(
              image: AssetImage('assets/security.jpeg'),
              alignment: Alignment.bottomLeft,
              fit: BoxFit.none,
              scale: 2, // change size
              opacity: 0.6,
            ),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 10.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 20.0),

                        Text(
                          'Theme Prefrence',
                          style: AppWidget.settingTextFieldStyle(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 0.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 10.0),
                        Container(
                          child: Text(
                            'Notifications',
                            style: AppWidget.settingTextFieldStyle(),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(left: 140.0),

                          child: Transform.scale(
                            scale: 0.7,
                            child: Switch(
                              value: _isAllowed,
                              activeThumbColor: const Color.fromARGB(
                                255,
                                141,
                                198,
                                251,
                              ), // thumb
                              onChanged: (value) {
                                setState(() => _isAllowed = value);
                              },
                            ),
                          ),
                        ),
                      ],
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 20.0),

                        Text(
                          'Font Size',
                          style: AppWidget.settingTextFieldStyle(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30.0),
              Container(
                margin: const EdgeInsets.only(left: 40.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,

                  children: [
                    Text(
                      'Security & Privacy',
                      style: AppWidget.boldTextFieldStyle(),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 8.0),
                        Container(
                          child: Text(
                            'Biometric Authentication',
                            style: AppWidget.settingTextFieldStyle(),
                          ),
                        ),

                        Container(
                          margin: const EdgeInsets.only(left: 40.0),

                          child: Transform.scale(
                            scale: 0.7,
                            child: Switch(
                              value: _isEnabled,
                              activeThumbColor: const Color.fromARGB(
                                255,
                                141,
                                198,
                                251,
                              ), // thumb
                              onChanged: (v) async {
                                // Optionally ask for one-time auth here before enabling
                                await _updateBiometricPref(v);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const SizedBox(width: 10.0, height: 2.0),
                        Container(
                          child: Text(
                            'Fingerprint | Face',
                            style: AppWidget.settingsubTextFieldStyle(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 0.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(width: 10.0, height: 8.0),
                        Container(
                          child: Text(
                            'Keep Amount Masked',
                            style: AppWidget.settingTextFieldStyle(),
                          ),
                        ),

                        Container(
                          margin: const EdgeInsets.only(left: 60.0),

                          child: Transform.scale(
                            scale: 0.7,
                            child: Switch(
                              value: _isMasked,
                              activeThumbColor: const Color.fromARGB(
                                255,
                                141,
                                198,
                                251,
                              ), // thumb
                              onChanged: (value) {
                                setState(() => _isMasked = value);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const SizedBox(width: 10.0, height: 2.0),
                        Container(
                          child: Text(
                            'Recommendrd to hide money ammount',
                            style: AppWidget.settingsubTextFieldStyle(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 30.0,
                ),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(0, 255, 255, 255),
                  borderRadius: BorderRadius.circular(12.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(25),
                      spreadRadius: 3,
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
