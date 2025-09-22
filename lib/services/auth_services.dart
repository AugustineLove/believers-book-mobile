import 'package:believers_book/constants/firebase_constants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class AuthService {
  // Register
  Future<User?> register(String email, String password, String firstName, String lastName, String gender) async {
    final result = await mAuth.createUserWithEmailAndPassword(email: email, password: password);
    final user = result.user;

    if (user != null) {
      final newUser = AppUser(
        uid: user.uid,
        firstName: firstName,
        lastName: lastName,
        email: email,
        gender: gender,
      );

      await fireStore.collection('users').doc(user.uid).set(newUser.toMap());
    }

    return user;
  }

  // Login
  Future<User?> login(String email, String password) async {
    final result = await mAuth.signInWithEmailAndPassword(email: email, password: password);
    return result.user;
  }

  // Fetch User
  Future<AppUser?> getUserDetails(String uid) async {
    final doc = await fireStore.collection('users').doc(uid).get();
    if (doc.exists) return AppUser.fromMap(doc.data()!);
    return null;
  }

  // Logout
  Future<void> logout() async {
    await mAuth.signOut();
  }

  Stream<User?> get authChanges => mAuth.authStateChanges();
}
