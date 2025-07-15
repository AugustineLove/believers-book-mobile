import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/screens/saved_verses_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import 'saved_verses_widget.dart';
import 'package:url_launcher/url_launcher.dart';


class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? primaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ?? const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF1C1C1C), const Color(0xFF121212)]
                : [Colors.white, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: primaryColor,
                  child: Icon(Icons.person, size: 48, color: Colors.white),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Only Believe",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const Text(
                  "Believer • Voice of God",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),

                const SizedBox(height: 32),
                

                // 🔄 Theme toggle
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

                // 📩 Feedback
                ListTile(
  leading: Icon(Icons.feedback_outlined, color: primaryColor),
  title: const Text("Send Suggestion or Feedback"),
  subtitle: const Text("Help us improve this app for believers"),
  onTap: () {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Contact Us",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.whatshot, color: Colors.green),
                title: const Text("Chat on WhatsApp"),
                onTap: () async {
                  final url = Uri.parse("https://wa.me/233593528296");
                  final canLaunch = await canLaunchUrl(url);
print("Can launch: $canLaunch");
                  if (await canLaunchUrl(url)) {
                    launchUrl(url, mode: LaunchMode.externalApplication);
                  }
                },
              ),
              ListTile(
                leading: Icon(Icons.email_outlined, color: primaryColor),
                title: const Text("Send Email"),
                onTap: () async {
                  final email = Uri(
                    scheme: 'mailto',
                    path: 'augustinelovestephens@gmail.com',
                    query: 'subject=Believers Book Feedback',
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


                // 🧭 About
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

                // 📝 SAVED VERSES
                // 📖 View Saved Verses
ListTile(
  leading: Icon(Icons.bookmark, color: primaryColor),
  title: const Text("View Saved Verses"),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SavedVersesScreen()),
    );
  },
),


                const SizedBox(height: 32),

                // 🌟 Coming Soon
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      "Coming Soon:",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text("• Verse of the Day Notifications"),
                    Text("• Daily Devotionals for Believers"),
                    Text("• Believer's Community Forum"),
                  ],
                ),

                const SizedBox(height: 40),

                const Text(
                  "Made with ❤️ for believers everywhere\nVoice of God believers, we salute you!",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
