// lib/models/quiz_category_model.dart
import 'package:believers_book/models/quiz_model.dart'; // Import your existing QuizModel

class QuizCategory {
  final String name;
  final String description;
  final String imageUrl; // Optional: for category icons/images
  final List<QuizQuestion> questions; // List of questions for this category

  QuizCategory({
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.questions,
  });
}