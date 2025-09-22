import 'package:believers_book/screens/login_screen.dart';
import 'package:believers_book/screens/register_screen.dart';
import 'package:believers_book/screens/saved_verses_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/colors.dart';
import '../providers/theme_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<Map<String, dynamic>?> _getUserDetails() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc =
        await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    return doc.data();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      appBar: AppBar(
        title: const Text("Profile"),
        backgroundColor: isDark ? darkScaffold : primaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ??
            const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [darkScaffold, darkScaffold]
                : [Colors.white, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: FutureBuilder<Map<String, dynamic>?>(
              future: _getUserDetails(),
              builder: (context, snapshot) {
                final userData = snapshot.data;

                String displayName = "Only Believe";
                String initials = "";

                if (snapshot.connectionState == ConnectionState.waiting) {
                  displayName = "Loading...";
                } else if (user != null && userData != null) {
                  final firstName = userData['firstName'] ?? '';
                  final lastName = userData['lastName'] ?? '';
                  final gender = userData['gender'] ?? 'Male';
                  final prefix = gender == 'Female' ? 'Sis' : 'Bro';
                  displayName = "$prefix. $firstName $lastName";

                  if (firstName.isNotEmpty && lastName.isNotEmpty) {
                    initials =
                        "${firstName[0].toUpperCase()}${lastName[0].toUpperCase()}";
                  } else {
                    initials = "😊";
                  }
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: primaryColor,
                      child: Text(
                        initials.isNotEmpty ? initials : "😊",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 24,
                            color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      displayName,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      "Believer • Voice of God",
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    const SizedBox(height: 32),

                    // Toggle theme
                    ListTile(
                      leading: Icon(
                        isDark ? Icons.light_mode : Icons.dark_mode,
                        color: primaryColor,
                      ),
                      title: const Text("Toggle Theme"),
                      trailing: Switch(
                        value: isDark,
                        activeColor: primaryColor,
                        onChanged: (_) => themeProvider.toggleTheme(),
                      ),
                    ),

                    const Divider(height: 32),

                    // Feedback
                    ListTile(
                      leading: Icon(Icons.feedback_outlined, color: primaryColor),
                      title: const Text("Send Suggestion or Feedback"),
                      subtitle:
                          const Text("Help us improve this app for believers"),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          shape: const RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.vertical(top: Radius.circular(20)),
                          ),
                          backgroundColor:
                              isDark ? darkScaffold : Colors.white,
                          builder: (_) {
                            return Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    "Contact Us",
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 16),
                                  ListTile(
                                    leading:
                                        const Icon(Icons.whatshot, color: Colors.green),
                                    title: const Text("Chat on WhatsApp"),
                                    onTap: () async {
                                      final url =
                                          Uri.parse("https://wa.me/233593528296");
                                      if (await canLaunchUrl(url)) {
                                        launchUrl(url,
                                            mode: LaunchMode.externalApplication);
                                      }
                                    },
                                  ),
                                  ListTile(
                                    leading: Icon(Icons.email_outlined,
                                        color: primaryColor),
                                    title: const Text("Send Email"),
                                    onTap: () async {
                                      final email = Uri(
                                        scheme: 'mailto',
                                        path: 'augustinelovestephens@gmail.com',
                                        query:
                                            'subject=Believers Book Feedback',
                                      );
                                      if (await canLaunchUrl(email)) {
                                        launchUrl(email);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),

                    // About
                    ListTile(
                      leading: Icon(Icons.info_outline, color: primaryColor),
                      title: const Text("About the App"),
                      onTap: () {
                        showAboutDialog(
                          context: context,
                          applicationName: "Believers Book",
                          applicationVersion: "1.0.2",
                          applicationLegalese: "© 2025 Only Believe Ministry",
                        );
                      },
                    ),

                    const Divider(height: 32),

                    // Saved Verses
                    ListTile(
                      leading: Icon(Icons.bookmark, color: primaryColor),
                      title: const Text("View Saved Verses"),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const SavedVersesScreen()),
                        );
                      },
                    ),

                    const SizedBox(height: 32),

                    const Text(
                      "Coming Soon:",
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    const Text("• Verse of the Day Notifications"),
                    const Text("• Believer's Community Forum"),
                    const SizedBox(height: 40),

                    const Text(
                      "Made with ❤️ for believers everywhere\nVoice of God believers, we salute you!",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    const SizedBox(height: 40),

                    // Auth Buttons
                    user != null
                        ? ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 32, vertical: 12),
                            ),
                            icon: const Icon(Icons.logout, color: Colors.white),
                            label: const Text(
                              "Sign Out",
                              style: TextStyle(color: Colors.white),
                            ),
                            onPressed: () async {
                              await FirebaseAuth.instance.signOut();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text("Signed out successfully")),
                              );
                            },
                          )
                        : Column(
                            children: [
                              ElevatedButton.icon(
                                icon: const Icon(Icons.login),
                                label: const Text("Sign In"),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const LoginScreen()),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.person_add),
                                label: const Text("Sign Up"),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const RegisterScreen()),
                                  );
                                },
                              ),
                            ],
                          ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
