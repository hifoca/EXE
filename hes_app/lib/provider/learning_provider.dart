import 'package:flutter/material.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import '../models/quiz.dart';
import '../service/learning_service.dart';

class LearningProvider extends ChangeNotifier {
  final LearningService _service = LearningService();
  
  List<Quiz> _quizzes = [];
  List<int> _completedSituationIds = [];
  bool _isLoading = false;

  List<Quiz> get quizzes => _quizzes;
  List<int> get completedSituationIds => _completedSituationIds;
  bool get isLoading => _isLoading;

  Future<void> fetchQuizzesBySituation(int situationId) async {
    _isLoading = true;
    _quizzes = [];
    notifyListeners();
    _quizzes = await _service.getQuizzesBySituation(situationId);
    _isLoading = false;
    notifyListeners();

    // THEO DÕI: Người dùng bắt đầu xem Quiz của một chủ đề
    Posthog().capture(
      eventName: 'learning_quiz_viewed',
      properties: {'situation_id': situationId},
    );
  }

  Future<void> fetchLearningData(int userId) async {
    _isLoading = true;
    notifyListeners();
    _completedSituationIds = await _service.getCompletedSituationIds(userId);
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> submitResult({
    required int userId, 
    required int situationId,
    required List<Map<String, dynamic>> results, 
    required int totalPoints
  }) async {
    _isLoading = true;
    notifyListeners();

    final success = await _service.submitQuizSession(
      userId: userId,
      situationId: situationId,
      results: results,
      totalPointsEarned: totalPoints,
    );

    if (success) {
      await fetchLearningData(userId);
      // THEO DÕI: Hoàn thành bài trắc nghiệm và nhận điểm
      Posthog().capture(
        eventName: 'learning_quiz_completed',
        properties: {
          'situation_id': situationId,
          'score_earned': totalPoints,
          'is_perfect': totalPoints > 0,
        },
      );
    }

    _isLoading = false;
    notifyListeners();
    return success;
  }
}
