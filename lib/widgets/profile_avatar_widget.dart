import 'package:believers_book/providers/auth_provider.dart';
import 'package:believers_book/screens/profile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({super.key});

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = Provider.of<MyAuthProvider>(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 8, bottom: 8.0),
      child: InkWell(
        onTap: (){
          Navigator.of(context).push(CupertinoPageRoute(builder: (context)=> ProfileScreen()));
        },
        child: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark ? const Color.fromARGB(255, 255, 255, 255) :  Colors.red,
          ),
          child: Center(child: Text(currentUser.getName(), style: TextStyle(color: isDark ? Colors.black : Colors.white)),)
        ),
      ),
    );
  }
}