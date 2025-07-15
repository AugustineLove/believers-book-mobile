import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/models/quiz_model.dart';
import 'package:flutter/material.dart';

class QuizScreen extends StatefulWidget {
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with TickerProviderStateMixin {
  late AnimationController _progressController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  
  int _currentIndex = 0;
  int _score = 0;
  bool _showAnswer = false;
  bool _quizCompleted = false;
  String? _selectedAnswer;
  List<bool> _answeredCorrectly = [];
  
  final List<QuizQuestion> _questions = [
  QuizQuestion(
    question: 'What did Brother Branham say is the greatest battle ever fought?',
    options: [
      'Armageddon',
      'World War II',
      'The battle in the mind',
      'Spiritual warfare'
    ],
    answer: 'The battle in the mind',
    category: 'VOG',
    difficulty: 'Medium',
  ),
  QuizQuestion(
    question: 'According to Brother Branham, what is the evidence of the Holy Ghost?',
    options: [
      'Speaking in tongues',
      'Church membership',
      'Fruit of the Spirit',
      'Receiving the Word for your day'
    ],
    answer: 'Receiving the Word for your day',
    category: 'VOG',
    difficulty: 'Hard',
  ),
  QuizQuestion(
    question: 'In the sermon "The Seals", what did Brother Branham say the white horse rider represented?',
    options: ['Jesus Christ', 'The Holy Spirit', 'The antichrist spirit', 'The Pope'],
    answer: 'The antichrist spirit',
    category: 'VOG',
    difficulty: 'Hard',
  ),
  QuizQuestion(
    question: 'In Brother Branham’s testimony, what did the Voice tell him when he was a young boy under the tree?',
    options: [
      'You will be a preacher',
      'You were born under a sign',
      'Never drink or smoke',
      'Fear not, I am with you'
    ],
    answer: 'Never drink or smoke',
    category: 'VOG',
    difficulty: 'Medium',
  ),
  QuizQuestion(
    question: 'In what year was the photograph of the Pillar of Fire taken over Brother Branham’s head?',
    options: ['1946', '1950', '1963', '1965'],
    answer: '1950',
    category: 'VOG',
    difficulty: 'Medium',
  ),
  QuizQuestion(
    question: 'What is the mystery Brother Branham said would be revealed in the Laodicean age?',
    options: [
      'The antichrist',
      'Seven Seals',
      'The rapture',
      'Speaking in tongues'
    ],
    answer: 'Seven Seals',
    category: 'VOG',
    difficulty: 'Hard',
  ),
  QuizQuestion(
    question: 'What title did Brother Branham use for Jesus Christ in many sermons?',
    options: [
      'The Prophet King',
      'Jehovah of the Old, Jesus of the New',
      'The Man of Galilee',
      'The Son of Thunder'
    ],
    answer: 'Jehovah of the Old, Jesus of the New',
    category: 'VOG',
    difficulty: 'Medium',
  ),
  QuizQuestion(
    question: 'What did Brother Branham say is God’s provided place of worship today?',
    options: [
      'The church building',
      'A prayer mountain',
      'In Christ, the revealed Word',
      'Any quiet place'
    ],
    answer: 'In Christ, the revealed Word',
    category: 'VOG',
    difficulty: 'Hard',
  ),
  QuizQuestion(
    question: 'According to Brother Branham, what does “Serpent’s Seed” doctrine teach?',
    options: [
      'Satan fathered Cain',
      'Angels had children with humans',
      'Eve had twins from different fathers',
      'Cain was cursed for murder'
    ],
    answer: 'Satan fathered Cain',
    category: 'VOG',
    difficulty: 'Hard',
  ),
];


  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_fadeController);
    _fadeController.forward();
    _answeredCorrectly = List.filled(_questions.length, false);
  }

  @override
  void dispose() {
    _progressController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _checkAnswer(String selectedOption) {
    if (_showAnswer) return;
    
    setState(() {
      _selectedAnswer = selectedOption;
      _showAnswer = true;
    });

    final correct = _questions[_currentIndex].answer;
    final isCorrect = selectedOption == correct;
    
    if (isCorrect) {
      _score++;
      _answeredCorrectly[_currentIndex] = true;
    }

    _progressController.forward();

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (_currentIndex < _questions.length - 1) {
        _nextQuestion();
      } else {
        _completeQuiz();
      }
    });
  }

  void _nextQuestion() {
    _fadeController.reset();
    setState(() {
      _currentIndex++;
      _showAnswer = false;
      _selectedAnswer = null;
    });
    _progressController.reset();
    _fadeController.forward();
  }

  void _completeQuiz() {
    setState(() {
      _quizCompleted = true;
    });
  }

  void _restartQuiz() {
    setState(() {
      _currentIndex = 0;
      _score = 0;
      _showAnswer = false;
      _quizCompleted = false;
      _selectedAnswer = null;
      _answeredCorrectly = List.filled(_questions.length, false);
    });
    _progressController.reset();
    _fadeController.reset();
    _fadeController.forward();
  }

  Color _getOptionColor(String option) {
    if (!_showAnswer) return Theme.of(context).cardColor;
    
    final correct = _questions[_currentIndex].answer;
    if (option == correct) {
      return const Color.fromARGB(255, 0, 128, 4);
    } else if (option == _selectedAnswer && option != correct) {
      return const Color.fromARGB(255, 253, 56, 76);
    }
    return Theme.of(context).cardColor;
  }

  IconData _getOptionIcon(String option) {
    if (!_showAnswer) return Icons.radio_button_unchecked;
    
    final correct = _questions[_currentIndex].answer;
    if (option == correct) {
      return Icons.check_circle;
    } else if (option == _selectedAnswer && option != correct) {
      return Icons.cancel;
    }
    return Icons.radio_button_unchecked;
  }

  Color _getOptionIconColor(String option) {
    if (!_showAnswer) return Colors.grey;
    
    final correct = _questions[_currentIndex].answer;
    if (option == correct) {
      return Colors.green;
    } else if (option == _selectedAnswer && option != correct) {
      return Colors.red;
    }
    return Colors.grey;
  }

  String _getScoreMessage() {
    final percentage = (_score / _questions.length * 100).round();
    if (percentage >= 90) return "Excellent! You're a scholar! 🎉";
    if (percentage >= 75) return "Great job! Well done! 👏";
    if (percentage >= 60) return "Good work! Keep studying! 📚";
    if (percentage >= 40) return "Not bad! Room for improvement! 💪";
    return "Keep studying God's word! 🙏";
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_quizCompleted) {
      return _buildResultScreen();
    }

    final question = _questions[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Quizzes'),
        backgroundColor:  primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        
        children: [
          // Progress Section
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color:  primaryColor,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Column(
              
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Question ${_currentIndex + 1}/${_questions.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    Text(
                      'Score: $_score/${_questions.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white.withOpacity(0.3),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  minHeight: 6,
                ),
                
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text('Demo Mode', style: TextStyle(color: Colors.red)),
          
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Question Category and Difficulty
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            question.category,
                            style: TextStyle(
                              color: isDark ? lightPrimaryColor : primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getDifficultyColor(question.difficulty).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            question.difficulty,
                            style: TextStyle(
                              color: _getDifficultyColor(question.difficulty),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Question
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark? Colors.transparent : Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Text(
                        question.question,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 30),
                    
                    // Options
                    Expanded(
                      child: ListView.builder(
                        itemCount: question.options.length,
                        itemBuilder: (context, index) {
                          final option = question.options[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              child: Card(
                                elevation: _selectedAnswer == option ? 8 : 2,
                                color: isDark ? Colors.transparent : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                  side: BorderSide(
                                    color: _selectedAnswer == option 
                                        ? Color.fromARGB(255, 210, 221, 210) 
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 10,
                                  ),
                                  leading: Icon(
                                    _getOptionIcon(option),
                                    color: _getOptionIconColor(option),
                                  ),
                                  title: Text(
                                    option,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  onTap: () => _checkAnswer(option),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultScreen() {
    final percentage = (_score / _questions.length * 100).round();
    
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Trophy Icon
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.emoji_events,
                  size: 60,
                  color: primaryColor,
                ),
              ),
              
              const SizedBox(height: 30),
              
              // Quiz Complete
              const Text(
                'Quiz Complete!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 10),
              
              Text(
                _getScoreMessage(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color:  Colors.grey,
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Score Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      '$_score/${_questions.length}',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: percentage > 90 ? Colors.green : primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$percentage% Correct',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 20),
                    LinearProgressIndicator(
                      value: percentage / 100,
                      backgroundColor: Colors.grey.withOpacity(0.3),
                      valueColor: AlwaysStoppedAnimation<Color>( percentage > 90 ? Colors.green : primaryColor),
                      minHeight: 8,
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _restartQuiz,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try Again'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: percentage > 90 ? Colors.green : primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.home),
                      label: const Text('Home'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: BorderSide(color: primaryColor),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}