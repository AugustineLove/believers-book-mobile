import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/firebase_options.dart';
import 'package:believers_book/models/note_folder.dart';
import 'package:believers_book/models/note.dart';
import 'package:believers_book/providers/auth_provider.dart';
import 'package:believers_book/providers/font_provider.dart';
import 'package:believers_book/providers/hymn_font_provider.dart';
import 'package:believers_book/providers/note_provider.dart';
import 'package:believers_book/screens/bible_books_screen.dart';
import 'package:believers_book/screens/bible_verses_screen.dart';
import 'package:believers_book/services/store_user_token.dart';
import 'package:believers_book/widgets/believers_book_main.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'screens/bible_screen.dart';
import 'screens/hymns_screen.dart';
import 'screens/profile_screen.dart';
import 'providers/theme_provider.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  logger.d('🔔 Background message: ${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with platform-specific options
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  

  if (!kIsWeb) {
    final dir = await getApplicationDocumentsDirectory();
    await Hive.initFlutter(dir.path);
    Hive.registerAdapter(NoteFolderAdapter());
  Hive.registerAdapter(NoteAdapter());
    await Hive.openBox('bibleBookmarks');
    await Hive.openBox('bibleHighlights');

    

  await Hive.openBox<NoteFolder>('noteFolders');
  await Hive.openBox<Note>('notes');
  }

  // Create Android notification channel
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'default_channel',
    'Default',
    description: 'This channel is used for important notifications.',
    importance: Importance.high,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  // Initialize local notifications
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('app_icon');


  const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  // Request permission for notifications
  await FirebaseMessaging.instance.requestPermission();

  // Handle background messages
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(
    MultiProvider(
      providers: [
         ChangeNotifierProvider(create: (_) => MyAuthProvider()),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
        ),
        ChangeNotifierProvider(create: (_) => NoteProvider()),
        ChangeNotifierProvider(
          create: (_) => FontProvider(),
        ),
        ChangeNotifierProvider(create: (_) => HymnFontProvider()),
      ],
      child: const BelieversBookApp(),
    ),
  );
}


class BelieversBookApp extends StatelessWidget {
  const BelieversBookApp({super.key});



  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
  debugShowCheckedModeBanner: false,
  title: 'Believers Book',
  theme: ThemeData(
  brightness: Brightness.light,
  primarySwatch: Colors.blue,
  scaffoldBackgroundColor: Colors.white,
  appBarTheme: AppBarTheme(
    backgroundColor: primaryColor,
    foregroundColor: Colors.white,
    iconTheme: IconThemeData(color: Colors.white),
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
      fontSize: 20,
    ),
  ),
  bottomAppBarTheme: const BottomAppBarThemeData(
    color: Colors.white,
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: Colors.white,
    selectedItemColor: lightPrimaryColor,
    unselectedItemColor: Colors.grey,
    selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
    unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400),
  ),
),

darkTheme: ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: const Color(0xFF121212),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF1C1C1C),
    foregroundColor: Colors.white,
    iconTheme: IconThemeData(color: Colors.white),
    titleTextStyle: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
      fontSize: 20,
    ),
  ),
  bottomAppBarTheme: const BottomAppBarThemeData(
    color: Color(0xFF1E1E1E),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: const Color(0xFF1E1E1E),
    selectedItemColor: lightPrimaryColor,
    unselectedItemColor: Colors.grey,
    selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
    unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400),
  ),
),

  themeMode: themeProvider.themeMode,
  home: const BottomNavController(),
);

  }
}