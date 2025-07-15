class QuizQuestion {
  final String question;
  final List<String> options;
  final String answer;
  final String category;
  final String difficulty;

  QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
    required this.category,
    required this.difficulty,
  });

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'question': question,
      'options': options,
      'answer': answer,
      'category': category,
      'difficulty': difficulty,
    };
  }

  // Create from JSON
  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      question: json['question'],
      options: List<String>.from(json['options']),
      answer: json['answer'],
      category: json['category'],
      difficulty: json['difficulty'],
    );
  }
}