import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/services/auth_services.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class MyAuthProvider with ChangeNotifier {
  AppUser? _user;
  AppUser? get user => _user;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final _authService = AuthService();

  String getName() {
  if (_user != null) {
    return "${_user!.firstName.substring(0,1)}${_user!.lastName.substring(0,1)}";
  }
  return 'NA';
}


  MyAuthProvider() {
    _init(); // 👈 Listen to auth state changes
  }

  void _init() {
    FirebaseAuth.instance.authStateChanges().listen((firebaseUser) async {
      if (firebaseUser != null) {
        _user = await _authService.getUserDetails(firebaseUser.uid);
      } else {
        _user = null;
      }
      notifyListeners();
    });
  }

  Future<void> register(String email, String password, String firstName, String lastName, String gender) async {
    _isLoading = true;
    notifyListeners();

    final authUser = await _authService.register(email, password, firstName, lastName, gender);
    if (authUser != null) {
      _user = await _authService.getUserDetails(authUser.uid);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    final authUser = await _authService.login(email, password);
    if (authUser != null) {
      _user = await _authService.getUserDetails(authUser.uid);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.logout();
    _user = null;
    notifyListeners();
  }

  bool get isAuthenticated => _user != null;
}
