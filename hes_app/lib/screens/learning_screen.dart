import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';
import 'package:hes_app/provider/learning_provider.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/screens/instruction_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'quiz_screen.dart';

class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key});

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  final _supabase = Supabase.instance.client;
  List<SituationVersion> _allTopics = [];
  List<SituationVersion> _filteredTopics = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final learning = Provider.of<LearningProvider>(context, listen: false);

    try {
      final data = await _supabase.from('situation_versions').select('*, situations(*)');
      final list = (data as List).map((e) => SituationVersion.fromJson(e)).toList();
      
      if (mounted) {
        setState(() {
          _allTopics = list;
          _filteredTopics = list;
        });
      }

      if (auth.userProfile != null) {
        await learning.fetchLearningData(auth.userProfile!.userId);
      }
    } catch (e) {
      debugPrint('Lỗi tải dữ liệu học tập: $e');
    }
  }

  void _filterSearch(String query) {
    setState(() {
      _filteredTopics = _allTopics
          .where((topic) =>
              topic.versionTitle.toLowerCase().contains(query.toLowerCase()) ||
              (topic.titleRoot?.toLowerCase().contains(query.toLowerCase()) ?? false))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final learningProvider = Provider.of<LearningProvider>(context);
    final profile = authProvider.userProfile;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header mới: Thẻ nổi Floating Card cực đẹp, tránh trùng lặp với Header máy
          _buildFloatingHeader(profile?.totalPoints ?? 0),
          
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 5, 20, 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _filterSearch,
                decoration: InputDecoration(
                  hintText: 'Tìm chủ đề (Ví dụ: Bỏng, Gãy xương...)',
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
                  filled: true,
                  fillColor: Colors.transparent,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: _allTopics.isEmpty && learningProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredTopics.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _filteredTopics.length,
                        itemBuilder: (context, index) => _buildTopicCard(_filteredTopics[index], learningProvider.completedSituationIds),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingHeader(int points) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 15),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.12),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.auto_stories_rounded, color: AppColors.primary, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HES ACADEMY', 
                    style: TextStyle(
                      color: AppColors.textGrey, 
                      fontSize: 10, 
                      fontWeight: FontWeight.bold, 
                      letterSpacing: 1.2
                    )
                  ),
                  const Text(
                    'Trung tâm học tập', 
                    style: TextStyle(
                      color: AppColors.textDark, 
                      fontSize: 19, 
                      fontWeight: FontWeight.w900, 
                    ), 
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF00ACC1)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.stars_rounded, color: Colors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '$points', 
                    style: const TextStyle(
                      color: Colors.white, 
                      fontWeight: FontWeight.bold, 
                      fontSize: 15
                    )
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildTopicCard(SituationVersion item, List<int> completedIds) {
    bool isCompleted = completedIds.contains(item.situationId);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02), 
            blurRadius: 10, 
            offset: const Offset(0, 4)
          )
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 58, height: 58,
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(15),
            image: (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                ? DecorationImage(image: NetworkImage(item.imageUrl!), fit: BoxFit.cover)
                : null,
          ),
          child: (item.imageUrl == null || item.imageUrl!.isEmpty) 
              ? const Icon(Icons.healing_rounded, color: AppColors.primary, size: 26) 
              : null,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.versionTitle, 
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark), 
                overflow: TextOverflow.ellipsis
              )
            ),
            if (isCompleted) 
              const Icon(Icons.check_circle_rounded, color: Colors.green, size: 18),
          ],
        ),
        subtitle: const Text('Lý thuyết & Trắc nghiệm', style: TextStyle(fontSize: 11, color: Colors.grey)),
        trailing: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.05), shape: BoxShape.circle),
          child: const Icon(Icons.chevron_right_rounded, color: AppColors.primary, size: 20),
        ),
        onTap: () => _showTopicOptions(item),
      ),
    );
  }

  void _showTopicOptions(SituationVersion item) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(35))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(30, 15, 30, 35),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 45, height: 5, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 25),
            Text(item.versionTitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 30),
            _buildOptionButton(
              icon: Icons.chrome_reader_mode_rounded,
              title: 'Học lý thuyết',
              color: Colors.blueAccent,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => InstructionScreen(situation: item)));
              },
            ),
            const SizedBox(height: 12),
            _buildOptionButton(
              icon: Icons.quiz_rounded,
              title: 'Làm trắc nghiệm',
              color: Colors.orangeAccent,
              onTap: () {
                Navigator.pop(context);
                if (authProvider.user == null) {
                  Navigator.pushNamed(context, AppRoutes.login);
                } else {
                  if (item.situationId != null) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => QuizScreen(situationId: item.situationId!, title: item.versionTitle)));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionButton({required IconData icon, required String title, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20), 
          border: Border.all(color: color.withOpacity(0.12), width: 1.5)
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 15),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
            const Icon(Icons.chevron_right_rounded, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 80, color: Colors.grey[200]),
          const SizedBox(height: 15),
          const Text('Không tìm thấy chủ đề nào', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
