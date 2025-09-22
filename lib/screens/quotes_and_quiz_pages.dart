import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/screens/media_screen.dart';
import 'package:believers_book/screens/quiet_time_session.dart';
import 'package:believers_book/screens/quiz_category_screen.dart';
import 'package:flutter/material.dart';

class QuotesAndQuizPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DefaultTabController(
      length: 3, // Two tabs: Quotes and Quiz
      child: Scaffold(
        appBar: AppBar(
          title: Text('Read'),
          bottom: TabBar(
            indicatorColor: isDark ? Colors.white : primaryColor,
            labelStyle: TextStyle(color: isDark ? Colors.grey : Colors.white),
            unselectedLabelStyle: TextStyle(color: isDark ? Colors.grey : Colors.white),
            tabs: [
              Tab(icon: Icon(Icons.format_quote, color: isDark ? Colors.grey : Colors.white), text: 'Quotes'),
              Tab(icon: Icon(Icons.quiz, color: isDark ? Colors.grey : Colors.white), text: 'Quiz'),
              Tab(icon: Icon(Icons.photo, color: isDark ? Colors.grey : Colors.white), text: 'Media'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            QuietTimeScreen(),
            QuizCategoriesScreen(),
            MediaScreen()
          ],
        ),
      ),
    );
  }
}

