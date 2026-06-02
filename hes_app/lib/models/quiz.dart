class Quiz {
  final int quizId;
  final int situationId;
  final String questionText;
  final int pointsReward;
  final List<QuizOption> options;

  Quiz({
    required this.quizId,
    required this.situationId,
    required this.questionText,
    required this.pointsReward,
    required this.options,
  });

  factory Quiz.fromJson(Map<String, dynamic> json, List<QuizOption> options) {
    return Quiz(
      quizId: json['quiz_id'],
      situationId: json['situation_id'],
      questionText: json['question_text'] ?? '',
      pointsReward: json['points_reward'] ?? 10,
      options: options,
    );
  }
}

class QuizOption {
  final int optionId;
  final int quizId;
  final String optionText;
  final bool isCorrect;

  QuizOption({
    required this.optionId,
    required this.quizId,
    required this.optionText,
    required this.isCorrect,
  });

  factory QuizOption.fromJson(Map<String, dynamic> json) {
    return QuizOption(
      optionId: json['option_id'],
      quizId: json['quiz_id'],
      optionText: json['option_text'] ?? '',
      isCorrect: json['is_correct'] ?? false,
    );
  }
}
