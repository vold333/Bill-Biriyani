import 'dart:async';

import 'package:flutter/material.dart';
import 'package:email_validator/email_validator.dart'; 
import '../services/auth_service.dart';
import 'home_screen.dart';
import '/widgets/networkPopup.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool isLoading = false;

  late StreamSubscription _listener;

  @override
  void initState() {
    super.initState();
    _listener = InternetConnection().onStatusChange.listen((status) {
      if (status == InternetStatus.disconnected) {
        showAwesomeSnackBar(
          context: context,
          title: 'No Internet',
          message: 'Please check your internet connection!',
          contentType: ContentType.help,
        );
      } else if (status == InternetStatus.connected) {
        removeSnackBar();
      }
    });
  }

  @override
  void dispose() {
    _listener.cancel();
    removeSnackBar();
    super.dispose();
  }

  void login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        isLoading = true;
      });

      bool isLoggedIn = await AuthService.login(
        emailController.text.trim(),
        passwordController.text.trim(),
      );

      setState(() {
        isLoading = false;
      });

      if (isLoggedIn) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => HomeScreen()));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login Failed. Please check your credentials.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, // Allows content to render behind the app bar
      appBar: AppBar(
        title: Text('மண்சட்டி உணவகம்'),
        centerTitle: true,
        backgroundColor: Colors.transparent, // Makes the app bar transparent
        elevation: 0, // Removes shadow
        titleTextStyle: TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.black,
          fontSize: 20,
        ),
      ),
      body: Stack(
        children: [
          // Background Image
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/bg1.jpeg'), // Replace with your image path
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withOpacity(0.5),
                    BlendMode.darken,
                  ),
                ),
              ),
            ),
          ),
          // Shadowed Foreground Content
          Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(height: 100),
                      Text(
                        'Welcome Back!',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              offset: Offset(2, 2),
                              blurRadius: 4.0,
                              color: Colors.black87,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                      TextFormField(
                        controller: emailController,
                        decoration: InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25)),
                          prefixIcon: Icon(Icons.email),
                          fillColor: Colors.white,
                          filled: true,
                          errorStyle: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 14)
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '*Please enter your email';
                          } else if (!EmailValidator.validate(value.trim())) {
                            return '*Please enter a valid email';
                          }
                          return null;
                        },
                        keyboardType: TextInputType.emailAddress,
                      ),
                      SizedBox(height: 20),
                      TextFormField(
                        controller: passwordController,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25)),
                          prefixIcon: Icon(Icons.lock),
                          fillColor: Colors.white,
                          filled: true,
                          errorStyle: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 14)

                        ),
                        obscureText: true,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return '*Please enter your password';
                          } else if (value.length < 6) {
                            return '*Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: 30),
                      isLoading
                          ? CircularProgressIndicator()
                          : ElevatedButton.icon(
                              onPressed: login,
                              icon: Icon(Icons.login),
                              label: Text('Login', style: TextStyle(fontWeight: FontWeight.bold),),
                              style: ElevatedButton.styleFrom(
                                foregroundColor: Colors.green.shade800,
                                backgroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 24),
                                textStyle: TextStyle(fontSize: 18),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
