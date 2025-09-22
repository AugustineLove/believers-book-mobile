import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/main.dart';
import 'package:believers_book/providers/theme_provider.dart';
import 'package:believers_book/screens/bible_books_screen.dart';
import 'package:believers_book/screens/bible_screen.dart';
import 'package:believers_book/screens/bible_verses_screen.dart';
import 'package:believers_book/screens/hymns_screen.dart';
import 'package:believers_book/screens/notes_home_page.dart';
import 'package:believers_book/screens/profile_screen.dart';
import 'package:believers_book/screens/quiet_time_session.dart';
import 'package:believers_book/screens/quiz_category_screen.dart';
import 'package:believers_book/screens/quiz_screen.dart';
import 'package:believers_book/screens/quotes_and_quiz_pages.dart';
import 'package:believers_book/screens/sermon_details_page.dart';
import 'package:believers_book/screens/sermon_home_page.dart';
import 'package:believers_book/services/store_user_token.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

class BottomNavController extends StatefulWidget {
  const BottomNavController({super.key});

  @override
  State<BottomNavController> createState() => _BottomNavControllerState();
}

class _BottomNavControllerState extends State<BottomNavController> {
  int _currentIndex = 0;
  
  // Create unique navigator keys for each tab
  final Map<String, GlobalKey<NavigatorState>> _navigatorKeys = {
    'hymns': GlobalKey<NavigatorState>(),
    'bible': GlobalKey<NavigatorState>(),
    'sermons': GlobalKey<NavigatorState>(),
    'quiet': GlobalKey<NavigatorState>(),
    'note': GlobalKey<NavigatorState>(),
  };

  late List<Widget> _screens;
  late List<Widget> _tabScreens;

  @override
  void initState() {
    super.initState();
    
    _screens = [
      _buildTabNavigator(HymnsScreen(), 'hymns'),
      _buildTabNavigator(BibleScreen(), 'bible'),
      _buildTabNavigator(SermonDetailPage(), 'thetable'),
      _buildTabNavigator(QuotesAndQuizPage(), 'quiet'),
      _buildTabNavigator(NotesHomePage(), 'notes'),
    ];

    _tabScreens =[
      _buildTabNavigator(HymnsScreen(), 'hymns'),
      _buildTabNavigator(BibleScreen(), 'bible'),
      _buildTabNavigator(ProfileScreen(), 'profile'),
    ];
    
    saveAnonymousToken();
    requestPermission();
    setupNotificationHandlers();
  }

  FirebaseMessaging messaging = FirebaseMessaging.instance;

  void requestPermission() async {
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print('🔐 User granted permission: ${settings.authorizationStatus}');
  }

  void setupNotificationHandlers() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'default_channel',
              'General Notifications',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('📲 App opened from notification: ${message.data}');
      // You can navigate to a specific screen here
    });
  }

  Widget _buildTabNavigator(Widget screen, String tabKey) {
    return Navigator(
      key: _navigatorKeys[tabKey],
      onGenerateRoute: (RouteSettings settings) {
        return MaterialPageRoute(
          builder: (_) => screen,
        );
      },
    );
  }

  // Handle back button press for nested navigation
  Future<bool> _onWillPop() async {
    final NavigatorState? navigator = _navigatorKeys.values.elementAt(_currentIndex).currentState;
    
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
      return false;
    }
    
    return true;
  }

  bool _isTablet(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide >= 600;
  }

  final smallScreenNavItems = [
                BottomNavigationBarItem(
                  icon: Icon(Icons.music_note),
                  label: 'Hymns',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.book),
                  label: 'Bible',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.menu_book),
                  label: 'The Table',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.self_improvement),
                  label: 'Read',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.note),
                  label: 'Notes',
                ),
              ];
    final largeScreenNavItems = [
                BottomNavigationBarItem(
                  icon: Icon(Icons.music_note),
                  label: 'Hymns',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.book),
                  label: 'Bible',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).bottomAppBarTheme.color ?? Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            child: BottomNavigationBar(
              backgroundColor: isDark ? darkScaffold : Colors.white,
              currentIndex: _currentIndex,
              onTap: (index) => setState(() => _currentIndex = index),
              selectedItemColor: lightPrimaryColor,
              unselectedItemColor: Colors.grey,
              showUnselectedLabels: true,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
              type: BottomNavigationBarType.fixed, // This ensures all tabs are visible
              items: smallScreenNavItems,
            ),
          ),
        ),
      ),
    );
  }
}