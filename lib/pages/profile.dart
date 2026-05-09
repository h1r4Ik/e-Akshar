import 'package:e_akshar/pages/login.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/pages/settings.dart';

class Profile extends StatefulWidget {
  
  final VoidCallback? onTap;
  const Profile({super.key, this.onTap});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  Future<void> _showEditNameDialog() async {
    final user = FirebaseAuth.instance.currentUser;
    final initial = user?.displayName ?? user?.email?.split('@')[0] ?? '';
    final controller = TextEditingController(text: initial);

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Enter name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A2D90)),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      try {
        await user?.updateDisplayName(newName);
        await FirebaseAuth.instance.currentUser?.reload();
        setState(() {});
        // Optionally persist elsewhere (SharedPreferences / DB) if needed
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update name: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
  String _getUserName() {
    final user = FirebaseAuth.instance.currentUser;
    String name = user?.displayName ?? user?.email ?? 'Akshar';
    if (name.contains('@')) name = name.split('@')[0];
    return name;
  }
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
                  'Akshar Depo',
                  style: AppWidget.boldTextFieldStyle(),
                  textAlign: TextAlign.center,
                ),
              ),
            Expanded(
           
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 25),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                  
                   
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(width: 15,),
                              Row(
                                children: [
                                  Text(
                                    _getUserName(),
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1A2D90),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: _showEditNameDialog,
                                    child: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: Color(0xFF1A2D90),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 10),
                              Container(
                                margin: EdgeInsets.only(top: 5),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 5),
                                decoration: BoxDecoration(
                                  color:
                                      const Color.fromARGB(255, 242, 249, 255),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF1A2D90),
                                    width: 1,
                                  ),
                                ),
                               
                                child:  Text(
                                  'Admin',
                                  style: AppWidget.headerTextFieldStyle().copyWith(fontSize: 9),
                                ),
                              ),
                            //     IconButton(
                            // icon: const Icon(Icons.edit_outlined,size: 18,
                            //     color: Color.fromARGB(255, 80, 80, 80)),
                            // onPressed: () {},
                          // ),
                        
                            ],
                          ),
                         
                        
                      const SizedBox(height: 30),
                      ..._buildProfileOptions(context),
                      const Spacer(),
                      _buildFooter(),
                    ],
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
      'Settings': Icons.settings_outlined,
      'Log Out': Icons.logout,
    };

    return options.entries.map((entry) {
      final isDestructive = entry.key == 'Delete Account';
      final isLogout = entry.key == 'Log Out';
      final bool isMobile = MediaQuery.of(context).size.width <= 600;
      return ListTile(
        leading: Icon(entry.value,
            color: isDestructive ? Colors.red : const Color.fromARGB(255, 65, 65, 65)),
        title: Text(
          entry.key,
          style: TextStyle(
              color: isDestructive ? Colors.red : const Color.fromARGB(255, 29, 29, 29)),
        ),
        trailing: !isDestructive
            ? const Icon(Icons.arrow_forward_ios,
                color: Color(0xFF1A2D90), size: 16)
            : null,
        onTap: () async {
          if (isLogout) {
            await _confirmLogout(context);
          } else if (entry.key == 'Settings') {
       
            if (isMobile) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(), 
                ),
              );
            } else {
              if (widget.onTap != null) widget.onTap!();
            }
          }
        },
      );
    }).toList();
  }

  Future<void> _confirmLogout(BuildContext context) async {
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
      const Divider(color: Color.fromARGB(255, 76, 76, 76), thickness: 0.5),
      const Text(
        'Akshar Depo',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A2D90),
        ),
      ),
      const SizedBox(height: 5),
      const Text('Made With Eager',
          style: TextStyle(
            fontSize: 12,
          )),
      const SizedBox(height: 5),
      const Text('App Version: v2.2.44',style: TextStyle(
            fontSize: 12,
          )),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () {},
        child: const Text(
          'Copyright 2025 | Terms & Conditions',
          style: TextStyle(color: Colors.blue,fontSize: 12),
        ),
      ),
    ],
  );
}
