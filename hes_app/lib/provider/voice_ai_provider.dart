import 'package:flutter/material.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/models/situation_step.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:diacritic/diacritic.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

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
    Posthog().capture(eventName: 'voice_ai_reset');
    notifyListeners();
  }

  int incrementClick() {
    _nextClickCount++;
    Posthog().capture(
      eventName: 'voice_ai_manual_next_clicked',
      properties: {'count': _nextClickCount},
    );
    notifyListeners();
    return _nextClickCount;
  }

  Future<void> findSituation(String query) async {
    if (query.isEmpty) return;

    _isLoading = true;
    _steps = [];
    _currentSituation = null;
    _currentStepIndex = 0;
    notifyListeners();

    Posthog().capture(
      eventName: 'voice_ai_search_query',
      properties: {'raw_text': query},
    );

    try {
      String cleanQuery = removeDiacritics(query.toLowerCase()).trim();
      final stopWords = {'toi', 'dang', 'lam', 'sao', 'cho', 'cai', 'nay', 'the', 'nao', 'can', 'nhu', 'la', 'voi', 'bi'};
      List<String> userWords = cleanQuery.split(' ')
          .where((w) => w.length >= 2 && !stopWords.contains(w))
          .toList();

      if (userWords.isEmpty) userWords = [cleanQuery];
      String essentialQuery = userWords.join(' ');

      final response = await _supabase
          .from('situation_versions')
          .select('*, situations!inner(*)');

      List<dynamic> allData = response as List;
      dynamic bestMatch;
      int maxScore = 0;

      for (var item in allData) {
        String title = removeDiacritics((item['version_title'] ?? "").toString().toLowerCase());
        String rootTitle = removeDiacritics((item['situations']['title'] ?? "").toString().toLowerCase());
        String keywords = removeDiacritics((item['situations']['keywords'] ?? "").toString().toLowerCase());
        
        int currentScore = 0;
        if (title.contains(essentialQuery) || rootTitle.contains(essentialQuery) || keywords.contains(essentialQuery)) {
          currentScore += 100;
        }
        for (var word in userWords) {
          RegExp regex = RegExp('\\b$word\\b', caseSensitive: false);
          if (regex.hasMatch(title)) currentScore += 40;
          if (regex.hasMatch(rootTitle)) currentScore += 30;
          if (regex.hasMatch(keywords)) currentScore += 50;
        }
        if (currentScore > maxScore) {
          maxScore = currentScore;
          bestMatch = item;
        }
      }

      if (bestMatch != null && maxScore > 0) {
        _currentSituation = SituationVersion.fromJson(bestMatch);
        Posthog().capture(
          eventName: 'voice_ai_match_success',
          properties: {
            'situation': _currentSituation!.versionTitle,
            'score': maxScore,
          },
        );
        await fetchSteps(_currentSituation!.versionId);
      } else {
        Posthog().capture(
          eventName: 'voice_ai_match_failed',
          properties: {'query': query},
        );
      }
    } catch (e) {
      debugPrint('Lỗi AI: $e');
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
      debugPrint('Error: $e');
    }
  }

  void nextStep() {
    if (_currentStepIndex < _steps.length - 1) {
      _currentStepIndex++;
      Posthog().capture(
        eventName: 'voice_ai_step_changed',
        properties: {
          'direction': 'next',
          'step_index': _currentStepIndex,
          'situation': _currentSituation?.versionTitle ?? 'Unknown',
        },
      );
      notifyListeners();
    }
  }

  void previousStep() {
    if (_currentStepIndex > 0) {
      _currentStepIndex--;
      Posthog().capture(
        eventName: 'voice_ai_step_changed',
        properties: {
          'direction': 'previous',
          'step_index': _currentStepIndex,
          'situation': _currentSituation?.versionTitle ?? 'Unknown',
        },
      );
      notifyListeners();
    }
  }
}
