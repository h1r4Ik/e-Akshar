import 'package:e_akshar/pages/login.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/pages/settings.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      bool isDesktop = constraints.maxWidth > 1024;
      Widget content = Container(
        color: Colors.white,
        child: Column(
          children: [
            if (!isDesktop)
              AppBar(
                elevation: 2,
                backgroundColor: Colors.white,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1A2D90)),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                title: Text(
                  'Akshar Enterprise',
                  style: AppWidget.boldTextFieldStyle(),
                  textAlign: TextAlign.center,
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 30,
                            backgroundColor: Color(0xFF1A2D90),
                            child: Icon(Icons.account_circle_rounded,
                                size: 50, color: Colors.white),
                          ),
                          const SizedBox(width: 20),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Akshar',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A2D90),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color:
                                      const Color.fromARGB(255, 242, 249, 255),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF1A2D90),
                                    width: 1,
                                  ),
                                ),
                                child: const Text(
                                  'Admin',
                                  style: TextStyle(color: Color(0xFF1A2D90)),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined,
                                color: Color(0xFF1A2D90)),
                            onPressed: () {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      ..._buildProfileOptions(context),
                      const SizedBox(height: 30),
                      _buildFooter(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      if (isDesktop) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Profile', style: AppWidget.boldTextFieldStyle()),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xFF1A2D90)),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: content,
        );
      } else {
        return Scaffold(
          backgroundColor: Colors.black.withOpacity(0.1),
          body: Row(
            children: [
              Container(
                width: MediaQuery.of(context).size.width * 0.85,
                decoration: const BoxDecoration(
                    borderRadius: BorderRadius.only(
                        topRight: Radius.circular(20),
                        bottomRight: Radius.circular(20))),
                child: content,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(color: Colors.transparent),
                ),
              ),
            ],
          ),
        );
      }
    });
  }


  

  List<Widget> _buildProfileOptions(BuildContext context) {
    final options = {
      'Linked bank accounts': Icons.account_balance_wallet_outlined,
      'Security & Privacy': Icons.security_outlined,
      'Settings': Icons.settings_outlined,
      'Switch Accounts': Icons.switch_account_outlined,
      'Log Out': Icons.logout,
      'Delete Account': Icons.delete_outline,
    };

    return options.entries.map((entry) {
      final isDestructive = entry.key == 'Delete Account';
      final isLogout = entry.key == 'Log Out';
      return ListTile(
        leading: Icon(entry.value,
            color: isDestructive ? Colors.red : const Color(0xFF1A2D90)),
        title: Text(
          entry.key,
          style: TextStyle(
              color: isDestructive ? Colors.red : const Color(0xFF1A2D90)),
        ),
        trailing: !isDestructive
            ? const Icon(Icons.arrow_forward_ios,
                color: Color(0xFF1A2D90), size: 16)
            : null,
        onTap: () async {
          if (isLogout) {
            await _confirmDeleteClient(context, '', '');
          } else if (entry.key == 'Settings') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const Settings(), // 👈 your settings page
              ),
            );
          }
        },
      );
    }).toList();
  }


  Future<void> _confirmDeleteClient(
      BuildContext context, String clientId, String displayName) async {
    final shouldLogOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Out'),
        content: Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log Out', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldLogOut == true) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', false);
      await FirebaseAuth.instance.signOut();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LogIn()),
        (route) => false,
      );
    }
  }
}
  Widget _buildFooter() {
    return Column(
      children: [
        const Text(
          'Akshar Enterprise',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A2D90),
          ),
        ),
        const SizedBox(height: 5),
        const Text('Made with eager ὠ'),
        const SizedBox(height: 5),
        const Text('Updated latest version: v.1.0.0 Beta'),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () {},
          child: const Text(
            'Copyright 2025 | Terms & Conditions',
            style: TextStyle(color: Colors.blue),
          ),
        ),
      ],
    );
  }

