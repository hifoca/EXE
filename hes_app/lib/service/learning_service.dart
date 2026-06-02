import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/quiz.dart';

class LearningService {
  final _supabase = Supabase.instance.client;

  // Lấy danh sách câu hỏi theo ID tình huống
  Future<List<Quiz>> getQuizzesBySituation(int situationId) async {
    try {
      final quizData = await _supabase
          .from('quizzes')
          .select('*, quiz_options(*)')
          .eq('situation_id', situationId);

      return (quizData as List).map((q) {
        final options = (q['quiz_options'] as List)
            .map((o) => QuizOption.fromJson(o))
            .toList();
        return Quiz.fromJson(q, options);
      }).toList();
    } catch (e) {
      print('Error fetching quizzes: $e');
      return [];
    }
  }

  // Kiểm tra xem chủ đề này đã nhận thưởng chưa
  Future<bool> hasCompletedSituation(int userId, int situationId) async {
    try {
      final data = await _supabase
          .from('user_quiz_history')
          .select('quiz_id, quizzes!inner(situation_id)')
          .eq('user_id', userId)
          .eq('is_correct', true)
          .eq('quizzes.situation_id', situationId)
          .limit(1)
          .maybeSingle();
      
      return data != null;
    } catch (e) {
      print('Lỗi kiểm tra hoàn thành: $e');
      return false;
    }
  }

  // HÀM CHỐT HẠ: NỘP BÀI VÀ CỘNG ĐIỂM (CHỈ CỘNG 1 LẦN DUY NHẤT)
  Future<bool> submitQuizSession({
    required int userId,
    required int situationId,
    required List<Map<String, dynamic>> results, 
    required int totalPointsEarned
  }) async {
    try {
      // 1. Kiểm tra xem đã nhận điểm cho chủ đề này chưa
      bool alreadyRewarded = await hasCompletedSituation(userId, situationId);

      // 2. Lưu lịch sử trả lời vào bảng user_quiz_history
      final historyData = results.map((r) => {
        'user_id': userId,
        'quiz_id': r['quizId'],
        'is_correct': r['isCorrect'],
      }).toList();
      
      await _supabase.from('user_quiz_history').insert(historyData);

      // 3. CỘNG ĐIỂM VÀO BẢNG USERS
      if (totalPointsEarned > 0 && !alreadyRewarded) {
        // Lấy điểm hiện tại
        final userResponse = await _supabase
            .from('users')
            .select('total_points')
            .eq('user_id', userId)
            .single();
        
        int currentPoints = userResponse['total_points'] ?? 0;
        int newPoints = currentPoints + totalPointsEarned;

        // Cập nhật điểm mới
        await _supabase.from('users').update({
          'total_points': newPoints
        }).eq('user_id', userId);
        
        print('--- [SYSTEM] CỘNG ĐIỂM THÀNH CÔNG: +$totalPointsEarned PTS. TỔNG: $newPoints ---');
      } else if (alreadyRewarded) {
        print('--- [SYSTEM] CHỦ ĐỀ NÀY ĐÃ ĐƯỢC NHẬN THƯỞNG TRƯỚC ĐÓ ---');
      }

      return true;
    } catch (e) {
      print('--- [SYSTEM ERROR] LỖI NỘP BÀI HOẶC CỘNG ĐIỂM: $e ---');
      return false;
    }
  }

  // Lấy danh sách ID các tình huống người dùng đã hoàn thành (để hiện tích xanh)
  Future<List<int>> getCompletedSituationIds(int userId) async {
    try {
      final data = await _supabase
          .from('user_quiz_history')
          .select('quizzes(situation_id)')
          .eq('user_id', userId)
          .eq('is_correct', true);
      
      if (data == null) return [];
      
      final ids = (data as List).map((e) {
        final quiz = e['quizzes'];
        if (quiz is Map) return quiz['situation_id'] as int;
        if (quiz is List && quiz.isNotEmpty) return quiz[0]['situation_id'] as int;
        return 0;
      }).where((id) => id != 0).toSet().toList();
      
      return ids;
    } catch (e) {
      return [];
    }
  }
}
