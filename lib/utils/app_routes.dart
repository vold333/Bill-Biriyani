import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../screens/home_screen.dart';

class AppRoutes {
  static const login = '/login';
  static const home = '/home';

  static final routes = {
    login: (context) => LoginScreen(),
    home: (context) => HomeScreen(),
  };
}
