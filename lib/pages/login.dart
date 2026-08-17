import 'package:e_akshar/pages/manage_accounts.dart';
import 'package:e_akshar/widget/jumping_dots_loader.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../widget/snackbar.dart';

class LogIn extends StatefulWidget {
  static const routeName = '/auth';

  const LogIn({super.key});

  @override
  State<LogIn> createState() => _LogInState();
}

class _LogInState extends State<LogIn> with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool obscureText = true;
  String _status = '';
  bool _isLoading = false;
  late AnimationController _animationController;

  Future<void> _submit() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      // Save login state
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const ManageAccountsPage(entryFlow: true),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (e.message!.contains('network')) {
        setState(() => _status = 'Check your Internet Connection');
      }
      if (e.message!.contains('incorrect')) {
        setState(() => _status = 'Invalid email or password');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _forgotPassword(BuildContext context) async {
    if (emailController.text.trim().isEmpty) {
      setState(() => _status = 'Please enter your email');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: emailController.text.trim(),
      );
      if (!mounted) return;
      CustomSnackBar.show(
      context,
      message: 'Password reset email sent',
      type: SnackBarType.success,
    );
    } on FirebaseAuthException catch (e) {
      if (e.message!.contains('network')) {
        setState(() => _status = 'Check your Internet Connection');
      }
      if (e.message!.contains('user-not-found')) {
        setState(() => _status = 'No user found for that email');
      }
    }
  }
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _status = '');
      }
    });
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              bool isDesktop = constraints.maxWidth > 1024;
              Widget logo = Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                     
                      
                    ),
                    child: Image.asset('assets/logo_tr.png',
                        width: isDesktop ? 200 : 250),
                  ),
                 ],
              );
              Widget card = Container(
                width: isDesktop ? 500 : double.infinity,
                height: isDesktop ? constraints.maxHeight * 0.7 : null,
                margin: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 0 : 10.0,
                    vertical: isDesktop ? 0 : 20.0),
                padding: isDesktop
                    ? const EdgeInsets.all(40)
                    : const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
                child: Column(
                  mainAxisAlignment: isDesktop
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(
                          color: Theme.of(context).textTheme.labelSmall!.color),
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.alternate_email_outlined,
                            color: Theme.of(context).iconTheme.color),
                        hintText: "Email",
                        hintStyle: TextStyle(
                            color: Theme.of(context)
                                .textTheme
                                .labelSmall!
                                .color!
                                .withValues(alpha: 0.7)),
                        filled: false,
                    
                      
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passwordController,
                      obscureText: obscureText,
                      
                      style: TextStyle(
                          color: Theme.of(context).textTheme.labelSmall!.color),
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.password_outlined,
                            color: Theme.of(context).iconTheme.color),
                      hintText: "Password",
                      hintStyle: TextStyle(
                            color: Theme.of(context)
                                .textTheme
                                .labelSmall!
                                .color!
                                .withValues(alpha: 0.7)),
                        filled: false,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureText ? Iconsax.eye : Iconsax.eye_slash,
                          color: Theme.of(context).iconTheme.color,
                        ),
                        onPressed: () {
                          setState(() {
                            // Toggle password visibility
                            obscureText = !obscureText;
                          });
                        },),
                      ),
                      
                    ),
                    const SizedBox(height: 30),
                    if (_status.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        _status,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],

                    const SizedBox(height: 10),
                      Align(
                      alignment: Alignment.centerLeft,
                      child:
                   SizedBox(
                           width: 130,
                            height: 20,
                            child: 
                            GestureDetector(
                              onTap: () => _forgotPassword(context),
                              child:  Container(
                                
                              
                              child:
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Text(
                                    "Forgot Password?",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).textTheme.bodySmall?.color
                                  ),
                                  )
                                ],
                              ),
                            ),
                          ),),),
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerRight,
                      child:
                    _isLoading
                        ? JumpingDotsLoader()
                        : SizedBox(
                           width: 130,
                            height: 50,
                            child: 
                            GestureDetector(
                              onTap: _submit,
                              child:  Container(
                                decoration: BoxDecoration(
                                  border: Border(bottom: BorderSide(
                                    color: Theme.of(context).textTheme.titleLarge!.color!,
                                    width: 1.0,
                                  )),
                                ),
                              
                              child:
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    "Sign In",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).textTheme.titleLarge!.color,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 20,
                                      color: Theme.of(context).textTheme.titleLarge!.color,
                                  ),
                                ],
                              ),
                            ),
                          ),),),
                    const SizedBox(height: 24),
                  ],
                ),
              );
              if (isDesktop) {
                return Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: logo,
                      ),
                    ),
                    Expanded(
                      child: Center(child: card),
                    ),
                  ],
                );
              } else {
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 0.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 60),
                        logo,
                        card,
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }
}
