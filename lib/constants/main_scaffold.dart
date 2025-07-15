import 'package:flutter/material.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;
  final int selectedIndex;

  const MainScaffold({super.key, required this.child, required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        selectedItemColor: Colors.deepPurple,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          if (index == selectedIndex) return;
          if (index == 0) {
            Navigator.pushReplacementNamed(context, '/hymns');
          } else if (index == 1) {
            Navigator.pushReplacementNamed(context, '/bible');
          } else if (index == 2) {
            Navigator.pushReplacementNamed(context, '/profile');
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.music_note), label: 'Hymns'),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Bible'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
