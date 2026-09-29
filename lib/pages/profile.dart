
import 'package:e_akshar/pages/login.dart';
import 'package:e_akshar/pages/manage_accounts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_akshar/pages/settings.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:ui';

class Profile extends StatefulWidget {
  final VoidCallback? onTap;
  const Profile({super.key, this.onTap, this.account});
 final Map<String, dynamic>? account;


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
          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
          decoration: const InputDecoration(hintText: 'Enter name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      try {
        await user?.updateDisplayName(newName);
        // Force a UI update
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
    String getUserName() {
      final user = FirebaseAuth.instance.currentUser;
      String name = user?.displayName ?? user?.email ?? 'Anonymous';
      if (name.contains('@')) {
        name = name.split('@')[0];
      }
      return name;
    }

    return LayoutBuilder(builder: (context, constraints) {
      bool isDesktop = constraints.maxWidth > 1024;
      Widget content = Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        
        child: Column(
          children: [
            if (!isDesktop)
              AppBar(
                elevation: 2,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                leading: IconButton(
                  icon: Icon(Icons.arrow_back,
                      color: Theme.of(context).colorScheme.primary),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                title:
                // Text(
                //   'Akshar Depo',
                //   style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                //   textAlign: TextAlign.center,
                // ),
                _buildAccountSwitcher(context)
              ),
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.only(left: 0, right: 0, top: 30, bottom: 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                    
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(width: 30),
                        Row(
                          children: [
                            Text(
                              getUserName(),
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: _showEditNameDialog,
                              child: Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: Theme.of(context).secondaryHeaderColor,
                              ),
                            ),
                          ],
                        ),
                        // const SizedBox(width: 10),
                        // Container(
                        //   margin: EdgeInsets.only(top: 5),
                        //   padding:
                        //       EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                        //   decoration: BoxDecoration(
                        //     color: Theme.of(context).cardColor,
                        //     borderRadius: BorderRadius.circular(12),
                        //     border: Border.all(
                        //       color: const Color(0xFF1A2D90),
                        //       width: 1,
                        //     ),
                        //   ),
                        //   child: Text(
                        //     'Admin',
                        //     style: Theme.of(context)
                        //         .textTheme
                        //         .titleMedium
                        //         ?.copyWith(fontSize: 9),
                        //   ),
                        // ),
                      ],
                    ),
                    const SizedBox(height: 30),
                   
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
                      decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Column(
                      children: [
                    
                    ..._buildProfileOptions(context),],),),
                    const Spacer(),
                    _buildFooter(context),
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
            title:
                Text('Profile', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
          ),
          body: content,
        );
      } else {
        return Scaffold(
          backgroundColor:
              Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.1),
          body:
           ClipRRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(
                        sigmaX: 5,
                        sigmaY: 5,
                      ),
                     child: 
          Row(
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
                  child: Container(color: const Color.fromARGB(0, 0, 0, 0)),
                ),
              ),
            ],
          ),))
        );
      }
    });
  }

  Widget _buildAccountSwitcher(BuildContext context) {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
       

      

        final accounts = accountProvider.accounts;
        final activeAccount = accounts.firstWhere(
          (account) => account['id'] == accountProvider.activeAccountId,
          orElse: () => {},
        );
          final accountId = activeAccount['id'].toString();
                    final accountName = (activeAccount['name'] ??
                            activeAccount['displayName'] ??
                            accountId)
                        .toString();
                    

        return Text(accountName,style:Theme.of(context).appBarTheme.titleTextStyle?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color,fontWeight: FontWeight.w800));
  });
                  }
               
      
    
  

  List<Widget> _buildProfileOptions(BuildContext context) {
    int index = -1;
    bool isMobile = MediaQuery.of(context).size.width <= 600;
    final Map<String, IconData> options = {
      if (isMobile) 'Manage Accounts': Icons.account_circle_outlined,
      'Settings': Icons.settings_outlined,
      'Log Out': Icons.logout,
    };
    final totalOptions = options.length;
    
    bool isLast(index) => index == totalOptions - 1;
    return 
    options.entries.map((entry) {
      final isDestructive = entry.key == 'Delete Account';
      final isLogout = entry.key == 'Log Out';
      final bool isMobile = MediaQuery.of(context).size.width <= 600;
   index++;
   return Column(
        children: [
     
      
      Container(
        decoration: BoxDecoration(
         border: !isLast(index)
             ? Border(bottom: BorderSide(color: Theme.of(context).dividerColor.withAlpha(150), width: 0.5))
             : null,
        ),
        child:
        Column(
          children: [
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        leading: Icon(
          entry.value,
          color: Theme.of(context).textTheme.titleSmall?.color,
        ),
        style: ListTileStyle.drawer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.55),
        title: Text(
          entry.key,
          style: TextStyle(
            fontSize: 16,
             color: Theme.of(context).textTheme.titleSmall?.color,
        ),),
        trailing: !isDestructive
            ? Icon(Icons.arrow_forward_ios,
                color: Theme.of(context).iconTheme.color, size: 16)
            : null,
        onTap: () async {
          if (isLogout) {
            await _confirmLogout(context);
          } else if (entry.key == 'Manage Accounts') {
            if (isMobile) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ManageAccountsPage(),
              ),
            );
            }
            else {
              widget.onTap?.call(); // parent must map this to index 15
            }
          } else if (entry.key == 'Settings') {
            if (isMobile) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SettingsScreen(),
      ),
    );
  } else {
    widget.onTap?.call(); // parent must map this to index 14
  }
          }
        },
      ),
      
      ],),)],);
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



Widget _buildFooter(context) {
   return Consumer<AccountProvider>(
      builder: (context, accountProvider, child) {
       
  final account = accountProvider.accounts.firstWhere(
    (account) => account['id'] == accountProvider.activeAccountId,
    orElse: () => {},
  );
  final logoAsset = account['logoAsset']?.toString() ?? '';
  ImageProvider? imageProvider;
    if (logoAsset.isNotEmpty) {
      imageProvider = AssetImage(logoAsset);
    }
  return Column(
    children: [
      Container(height: 80, width: double.infinity, 
        decoration: BoxDecoration(
     
      borderRadius: BorderRadius.circular(8),
      ), child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
       Text(
        'e - Akshar',
        style: TextStyle(
            fontSize: 18,
            fontFamily: 'Roboto',
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor),
      ),
      const SizedBox(height:5), 
                                                                                                                                                                                    
      Text('v2.5.47  |  ©️ 2026', style: TextStyle( color: Theme.of(context).textTheme.titleSmall?.color?.withAlpha(180)??Colors.grey,fontSize: 13)),
      
    
    ],
      ),
  ),
  
                 Container(
                  width: double.infinity,
                padding: EdgeInsets.all(2),
                  decoration: BoxDecoration(

                 
                    color: Theme.of(context).colorScheme.secondary.withAlpha(100),
                  ),
                 
                ),
                const SizedBox(height: 3),
               Container(
                width: double.infinity,
                padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(

                   
                    color: Theme.of(context).primaryColor.withAlpha(100),
                  ),
                 
                ),],
  );
      });
}
