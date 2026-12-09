import 'package:flutter/material.dart';
import 'package:leftover_mobile/theme/app_design.dart';

import 'recipe/katalog_resep_page.dart';
import 'pantry_tracker_page.dart';
import 'shopping_list_page.dart';
import 'favorite/favorit_page.dart';
import 'profile_page.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;
  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  final List<Widget> _pages = const [
    KatalogResepPage(),
    PantryTrackerPage(),
    ShoppingListPage(),
    FavoritPage(),
    ProfilePage(), // <-- ganti ReviewsPage()
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalInset = constraints.maxWidth * 0.04;
          final bottomInset = MediaQuery.of(context).padding.bottom + 8;

          return Stack(
            fit: StackFit.expand,
            children: [
              _pages[_selectedIndex],
              Positioned(
                left: horizontalInset,
                right: horizontalInset,
                bottom: bottomInset,
                child: _FloatingNavigationBar(
                  currentIndex: _selectedIndex,
                  onTap: _onItemTapped,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FloatingNavigationBar extends StatelessWidget {
  const _FloatingNavigationBar({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _icons = [
    Icons.home,
    Icons.kitchen,
    Icons.shopping_cart,
    Icons.favorite,
    Icons.person,
  ];

  static const _darkGreen = AppColors.forest;
  static const _cream = AppColors.cream;
  static const _inactiveIcon = Color(0xFFB7AEA9);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_icons.length, (index) {
          final isSelected = index == currentIndex;

          return Expanded(
            child: Center(
              child: Material(
                color: isSelected ? _darkGreen : Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onTap(index),
                  child: SizedBox(
                    width: 50,
                    height: 50,
                    child: Icon(
                      _icons[index],
                      size: 26,
                      color: isSelected ? _cream : _inactiveIcon,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
