import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/models/quiz.dart';
import 'package:hes_app/provider/learning_provider.dart';
import 'package:hes_app/provider/auth_provider.dart';

class QuizScreen extends StatefulWidget {
  final int situationId;
  final String title;

  const QuizScreen({super.key, required this.situationId, required this.title});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _currentIndex = 0;
  int? _selectedOptionId;
  bool _isAnswered = false;
  int _score = 0;
  final List<Map<String, dynamic>> _results = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<LearningProvider>(context, listen: false).fetchQuizzesBySituation(widget.situationId);
    });
    
    // THEO DÕI: Bắt đầu làm Quiz
    Posthog().capture(
      eventName: 'quiz_started',
      properties: {
        'situation_id': widget.situationId,
        'situation_title': widget.title,
      },
    );
  }

  void _checkAnswer(QuizOption option, int quizId) {
    if (_isAnswered) return;

    setState(() {
      _selectedOptionId = option.optionId;
      _isAnswered = true;
      if (option.isCorrect) {
        _score++;
      }
      _results.add({
        'quizId': quizId,
        'isCorrect': option.isCorrect,
      });

      // THEO DÕI: Trả lời từng câu
      Posthog().capture(
        eventName: 'quiz_answer_submitted',
        properties: {
          'situation_id': widget.situationId,
          'quiz_id': quizId,
          'is_correct': option.isCorrect,
        },
      );
    });
  }

  void _nextQuestion(List<Quiz> quizzes) {
    if (_currentIndex < quizzes.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOptionId = null;
        _isAnswered = false;
      });
    } else {
      _showResultDialog(quizzes);
    }
  }

  void _showResultDialog(List<Quiz> quizzes) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final learning = Provider.of<LearningProvider>(context, listen: false);
    int total = quizzes.length;
    
    // THEO DÕI: Hoàn thành Quiz
    Posthog().capture(
      eventName: 'quiz_finished',
      properties: {
        'situation_id': widget.situationId,
        'score': _score,
        'total': total,
        'accuracy': total > 0 ? (_score / total) : 0,
      },
    );

    if (auth.userProfile != null && _score > 0 && _results.isNotEmpty) {
      await learning.submitResult(
        userId: auth.userProfile!.userId,
        situationId: widget.situationId,
        results: _results,
        totalPoints: _score * 10,
      );
      if (auth.user != null) {
        await auth.fetchUserProfile(auth.user!.id);
      }
    }

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hoàn thành thử thách!', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 80, color: Colors.amber),
            const SizedBox(height: 20),
            Text('Chủ đề: ${widget.title}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text('Bạn trả lời đúng $_score / $total câu hỏi.'),
            const SizedBox(height: 10),
            Text('Bạn nhận được ${_score * 10} điểm HES!', 
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: 18)),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('HOÀN TẤT'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final learningProvider = Provider.of<LearningProvider>(context);
    final quizzes = learningProvider.quizzes;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.title.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: Colors.black,
      ),
      body: learningProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : quizzes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.quiz_outlined, size: 60, color: Colors.grey),
                      const SizedBox(height: 10),
                      const Text('Chủ đề này hiện chưa có câu hỏi trắc nghiệm.'),
                      const SizedBox(height: 20),
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('QUAY LẠI'))
                    ],
                  ),
                )
              : _buildQuizContent(quizzes),
    );
  }

  Widget _buildQuizContent(List<Quiz> quizzes) {
    final quiz = quizzes[_currentIndex];

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(
            value: (_currentIndex + 1) / quizzes.length,
            backgroundColor: AppColors.secondary,
            color: AppColors.primary,
            minHeight: 6,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 30),
          Text(
            'Câu hỏi ${_currentIndex + 1}/${quizzes.length}',
            style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          Text(
            quiz.questionText,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 30),
          Expanded(
            child: ListView.builder(
              itemCount: quiz.options.length,
              itemBuilder: (context, index) {
                final option = quiz.options[index];
                return _buildOptionItem(option, quiz.quizId);
              },
            ),
          ),
          const SizedBox(height: 20),
          if (_isAnswered)
            ElevatedButton(
              onPressed: () => _nextQuestion(quizzes),
              child: Text(_currentIndex < quizzes.length - 1 ? 'CÂU TIẾP THEO' : 'XEM KẾT QUẢ'),
            ),
        ],
      ),
    );
  }

  Widget _buildOptionItem(QuizOption option, int quizId) {
    Color borderColor = Colors.grey.shade300;
    Color bgColor = Colors.white;
    IconData? icon;

    if (_isAnswered) {
      if (option.isCorrect) {
        borderColor = Colors.green;
        bgColor = Colors.green.withOpacity(0.1);
        icon = Icons.check_circle;
      } else if (_selectedOptionId == option.optionId) {
        borderColor = Colors.red;
        bgColor = Colors.red.withOpacity(0.1);
        icon = Icons.cancel;
      }
    } else if (_selectedOptionId == option.optionId) {
      borderColor = AppColors.primary;
      bgColor = AppColors.secondary.withValues(alpha: 0.3);
    }

    return GestureDetector(
      onTap: () => _checkAnswer(option, quizId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option.optionText,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            if (icon != null) Icon(icon, color: borderColor),
          ],
        ),
      ),
    );
  }
}
