import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/quiz.dart';

class QuizService {
  final _db = FirebaseFirestore.instance;

  Future<List<Quiz>> fetchQuizzes() async {
    final snapshot = await _db.collection('quizzes').get();
    return snapshot.docs.map((doc) {
      return Quiz.fromMap(doc.id, doc.data());
    }).toList();
  }
}
