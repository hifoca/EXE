import 'package:flutter/material.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/models/situation_step.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:diacritic/diacritic.dart';

class VoiceAIProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;
  
  int _nextClickCount = 0; 
  SituationVersion? _currentSituation;
  List<SituationStep> _steps = [];
  int _currentStepIndex = 0;
  bool _isLoading = false;

  int get nextClickCount => _nextClickCount;
  SituationVersion? get currentSituation => _currentSituation;
  List<SituationStep> get steps => _steps;
  int get currentStepIndex => _currentStepIndex;
  bool get isLoading => _isLoading;

  void resetSession() {
    _nextClickCount = 0;
    _currentStepIndex = 0;
    _steps = [];
    _currentSituation = null;
    notifyListeners();
  }

  int incrementClick() {
    _nextClickCount++;
    debugPrint('--- SỐ LẦN BẤM TIẾP THEO: $_nextClickCount ---');
    notifyListeners();
    return _nextClickCount;
  }

  Future<void> findSituation(String query) async {
    if (query.isEmpty) return;

    _isLoading = true;
    _steps = [];
    _currentSituation = null;
    notifyListeners();

    try {
      // 1. Chuẩn hóa câu nói của người dùng
      String cleanQuery = removeDiacritics(query.toLowerCase()).trim();
      // Chia thành các từ, giữ lại các từ có nghĩa
      List<String> queryWords = cleanQuery.split(' ').where((w) => w.length >= 2).toList();

      debugPrint('Đang tìm kiếm sâu với từ khóa: $queryWords');

      // 2. Lấy dữ liệu tình huống (Bao gồm cả phiên bản và dữ liệu gốc)
      final response = await _supabase
          .from('situation_versions')
          .select('*, situations(*)');

      if (response != null) {
        List<dynamic> allData = response as List;
        
        dynamic bestMatch;
        int highestScore = 0;

        for (var item in allData) {
          String title = removeDiacritics((item['version_title'] ?? "").toString().toLowerCase());
          String rootTitle = "";
          String keywords = "";
          
          if (item['situations'] != null) {
            rootTitle = removeDiacritics((item['situations']['title'] ?? "").toString().toLowerCase());
            keywords = removeDiacritics((item['situations']['keywords'] ?? "").toString().toLowerCase());
          }

          int score = 0;
          // Khớp chính xác cụm từ (ví dụ: "bỏng", "ong đốt") được điểm rất cao
          if (cleanQuery.contains(title) && title.isNotEmpty) score += 20;
          if (cleanQuery.contains(rootTitle) && rootTitle.isNotEmpty) score += 20;
          
          // Kiểm tra từng từ đơn lẻ
          for (var word in queryWords) {
            if (title.contains(word) && word.length > 2) score += 5;
            if (rootTitle.contains(word) && word.length > 2) score += 5;
            if (keywords.contains(word)) score += 10; // Ưu tiên Keywords trong DB
          }

          if (score > highestScore) {
            highestScore = score;
            bestMatch = item;
          }
        }

        if (bestMatch != null && highestScore > 0) {
          _currentSituation = SituationVersion.fromJson(bestMatch);
          debugPrint('ĐÃ KHỚP TÌNH HUỐNG: ${_currentSituation!.versionTitle} (Score: $highestScore)');
          await fetchSteps(_currentSituation!.versionId);
        } else {
          debugPrint('KHÔNG TÌM THẤY TÌNH HUỐNG PHÙ HỢP CHO: $query');
        }
      }
    } catch (e) {
      debugPrint('Error finding situation: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSteps(int versionId) async {
    try {
      final response = await _supabase
          .from('situation_steps')
          .select()
          .eq('version_id', versionId)
          .order('step_order', ascending: true);

      _steps = (response as List).map((e) => SituationStep.fromJson(e)).toList();
      _currentStepIndex = 0;
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching steps: $e');
    }
  }

  void nextStep() {
    if (_currentStepIndex < _steps.length - 1) {
      _currentStepIndex++;
      notifyListeners();
    }
  }

  void previousStep() {
    if (_currentStepIndex > 0) {
      _currentStepIndex--;
      notifyListeners();
    }
  }
}
