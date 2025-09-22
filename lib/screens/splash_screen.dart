import 'package:believers_book/widgets/believers_book_main.dart';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    _checkReady();
  }

  Future<void> _checkReady() async {
    // Simulate waiting for Hive + services to be ready
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() => _isReady = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isReady) {
      return const BottomNavController();
    }

    return  BottomNavController();
  }
}
