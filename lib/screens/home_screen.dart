import 'package:flutter/material.dart';
import 'products_screen.dart';
import 'billing_screen.dart';
import 'history_screen.dart';
import '../services/auth_service.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  final List<Widget> _screens = [
    ProductsScreen(),
    BillingScreen(),
    HistoryScreen(),
  ];

  void logout() async {
    await AuthService.logout();
    Navigator.pushReplacementNamed(context, '/login');
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
      backgroundColor: Colors.green.shade800, // Set the background color
      title: Text(
        'மண்சட்டி உணவகம்',
        style: TextStyle(
          fontFamily: 'Roboto', // Change font for a distinct look
          fontSize: 19, // Slightly larger font size for better visibility
          fontWeight: FontWeight.w500, // Make it bold
          color: Colors.white, // Keep text color white for contrast
        ),
      ),
      scrolledUnderElevation: 4, // Add subtle elevation for better design
      shadowColor: Colors.green.shade200, // Shadow with lighter green
      actions: [
        IconButton(
          onPressed: logout,
          icon: Icon(
            Icons.logout,
            color: Colors.white, // Icon color white for better contrast
          ),
          tooltip: 'Logout', // Add tooltip for better UX
        ),
      ],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(16), // Add a curve at the bottom
        ),
      ),
    ),
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: _screens,
        physics: const BouncingScrollPhysics(), // Add smooth scrolling
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.production_quantity_limits),
            label: 'Foods',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.currency_rupee),
            label: 'Billing',
            
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
        ],
        selectedItemColor: Colors.green.shade800, // Customize as per theme
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}
