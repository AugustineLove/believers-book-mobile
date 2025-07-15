class Question {
  final String question;
  final List<String> options;
  final int correctIndex;

  Question({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  factory Question.fromMap(Map<String, dynamic> map) {
    return Question(
      question: map['question'],
      options: List<String>.from(map['options']),
      correctIndex: map['correctIndex'],
    );
  }
}

class Quiz {
  final String id;
  final String title;
  final List<Question> questions;

  Quiz({
    required this.id,
    required this.title,
    required this.questions,
  });

  factory Quiz.fromMap(String id, Map<String, dynamic> data) {
    List<Question> questions = (data['questions'] as List)
        .map((q) => Question.fromMap(q))
        .toList();

    return Quiz(
      id: id,
      title: data['title'],
      questions: questions,
    );
  }
}
