import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'menu_screen.dart';
import 'profile_screen.dart'; // ✅ Added import

class MainNavigation extends StatefulWidget {
  final String restaurantId;
  const MainNavigation({super.key, required this.restaurantId});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomeScreen(restaurantId: widget.restaurantId),
      MenuScreen(restaurantId: widget.restaurantId),
      const Center(child: Text("Payment - Coming Soon")),
      ProfileScreen(restaurantId: widget.restaurantId), // ✅ Updated this line
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF1A1E43),
        selectedItemColor: Colors.orangeAccent,
        unselectedItemColor: Colors.white54,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu), label: "Menu"),
          BottomNavigationBarItem(icon: Icon(Icons.payment), label: "Payment"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}