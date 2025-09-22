// lib/screens/quiz_categories_screen.dart
import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/quiz_screen.dart';
import 'package:believers_book/models/quiz_category.dart';
import 'package:believers_book/models/quiz_model.dart'; // Import QuizQuestion
import 'package:believers_book/providers/theme_provider.dart';
import 'package:believers_book/screens/quiz_screen.dart'; // Import your QuizScreen
import 'package:believers_book/widgets/profile_avatar_widget.dart';
import 'package:believers_book/widgets/quiz_category_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// --- Dummy Data for Categories (Replace with your actual data) ---
// You would typically load this from a database or an API
final List<QuizCategory> quizCategories = [
  QuizCategory(
    name: "VoG Quizzes",
    description: "Test your knowledge on the Message of The Hour.",
    imageUrl: "assets/images/wmb_quiz.png", 
    questions: questions,
  ),
  QuizCategory(
    name: "New Testament",
    description: "Questions about the life of Jesus and early church.",
    imageUrl: "assets/images/new_testament.jpg", // Add this image
    questions: newTestament,
  ),
  QuizCategory(
    name: "Old Testament",
    description: "Explore the stories and laws of the Old Covenant.",
    imageUrl: "assets/images/old_testament.jpg", // Add this image
    questions: oldTestament,
  ),
  // Add more categories as needed
];
// --- End Dummy Data ---

class QuizCategoriesScreen extends StatelessWidget {
  const QuizCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
     
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, // 2 cards per row
            crossAxisSpacing: 16.0,
            mainAxisSpacing: 16.0,
            childAspectRatio: 0.8, // Adjust as needed
          ),
          itemCount: quizCategories.length,
          itemBuilder: (context, index) {
            final category = quizCategories[index];
            return QuizCategoryCard(category: category);
          },
        ),
      ),
    );
  }
}

