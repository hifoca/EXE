import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:diacritic/diacritic.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import 'package:hes_app/models/age_groups.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/screens/instruction_screen.dart';
import 'package:hes_app/widgets/map_icon_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();

  late Future<List<AgeGroup>> _ageGroupsFuture;
  Future<List<SituationVersion>>? _situationsFuture;

  int? _selectedAgeGroupId = 1;
  bool _isListView = false;

  @override
  void initState() {
    super.initState();
    _ageGroupsFuture = _fetchAgeGroups();
    _situationsFuture = _fetchSituationsByAgeGroup(1);
    
    // 2. THEO DÕI: Người dùng mở màn hình Home
    Posthog().capture(eventName: 'home_screen_viewed');
  }

  Future<void> _handleSearch(String query) async {
    // 3. THEO DÕI: Hành động tìm kiếm
    Posthog().capture(
      eventName: 'home_search_performed',
      properties: {'query': query},
    );

    if (query.isEmpty) {
      setState(() {
        _isListView = false;
        _selectedAgeGroupId = 1; 
        _situationsFuture = _fetchSituationsByAgeGroup(1);
      });
      return;
    }

    setState(() {
      _isListView = true;
      _selectedAgeGroupId = null; 

      _situationsFuture = _supabase
          .from('situation_versions')
          .select('*, situations(*)')
          .then((data) {
        List<SituationVersion> allItems = (data as List)
            .map((e) => SituationVersion.fromJson(e))
            .toList();

        String cleanQuery = removeDiacritics(query.toLowerCase()).trim();

        final results = allItems.where((item) {
          String cleanTitle = removeDiacritics(item.versionTitle.toLowerCase());
          return cleanTitle.contains(cleanQuery);
        }).toList();

        // THEO DÕI: Kết quả tìm kiếm
        Posthog().capture(
          eventName: 'home_search_results',
          properties: {
            'query': query,
            'result_count': results.length,
          },
        );

        return results;
      });
    });
  }

  // ================= DATA LOGIC =================
  Future<List<AgeGroup>> _fetchAgeGroups() async {
    final data = await _supabase.from('age_groups').select();
    List<AgeGroup> list = (data as List)
        .map((e) => AgeGroup.fromJson(e))
        .toList();
    list.sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  Future<List<SituationVersion>> _fetchSituationsByAgeGroup(
    int? ageGroupId,
  ) async {
    try {
      final ageGroupsData = await _supabase
          .from('age_groups')
          .select('age_group_id');
      int totalAgeGroups = (ageGroupsData as List).length;

      final allMapping = await _supabase
          .from('situation_version_age_groups')
          .select('version_id');
      Map<int, int> versionCounts = {};
      for (var row in allMapping as List) {
        int vId = row['version_id'];
        versionCounts[vId] = (versionCounts[vId] ?? 0) + 1;
      }

      var query = _supabase
          .from('situation_versions')
          .select('*, situations(*)');

      if (ageGroupId == null) {
        final data = await query;
        List<SituationVersion> allItems = (data as List)
            .map((e) => SituationVersion.fromJson(e))
            .toList();

        List<int> allMappedIds = versionCounts.keys.toList();
        return allItems.where((item) {
          bool isEverywhere =
              (versionCounts[item.versionId] ?? 0) >= totalAgeGroups;
          bool isNotMapped = !allMappedIds.contains(item.versionId);
          return isEverywhere || isNotMapped;
        }).toList();
      } else {
        final specificMapping = await _supabase
            .from('situation_version_age_groups')
            .select('version_id')
            .eq('age_group_id', ageGroupId);

        List<int> idsInThisAge = (specificMapping as List)
            .map((e) => e['version_id'] as int)
            .toList();

        List<int> strictlySpecificIds = idsInThisAge
            .where((id) => (versionCounts[id] ?? 0) < totalAgeGroups)
            .toList();

        if (strictlySpecificIds.isEmpty) return [];

        query = query.filter(
          'version_id',
          'in',
          '(${strictlySpecificIds.join(",")})',
        );
        final data = await query;
        return (data as List).map((e) => SituationVersion.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Lỗi: $e');
      return [];
    }
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F9FA),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(w),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAgeSection(w),
                    _buildSectionTitleRow(w),
                    _buildMainContent(w),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(double w) {
    return Padding(
      padding: EdgeInsets.fromLTRB(w * 0.05, 15, w * 0.05, 5),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: _handleSearch,
                decoration: InputDecoration(
                  hintText: "Tìm kiếm sơ cứu...",
                  prefixIcon: IconButton(
                    icon: const Icon(Icons.search, color: Colors.cyan),
                    onPressed: () => _handleSearch(_searchController.text),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const SizedBox(
            width: 50,
            height: 60,
            child: FittedBox(fit: BoxFit.contain, child: MapIconButton()),
          ),
        ],
      ),
    );
  }

  Widget _buildAgeSection(double w) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: w * 0.05, vertical: 10),
          child: const Text(
            "Đối tượng",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2D4B5E),
            ),
          ),
        ),
        FutureBuilder<List<AgeGroup>>(
          future: _ageGroupsFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData)
              return const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              );
            final groups = snapshot.data!;
            return SizedBox(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: groups.length,
                itemBuilder: (context, index) {
                  final group = groups[index];
                  final isSelected = _selectedAgeGroupId == group.id;
                  return GestureDetector(
                    onTap: () {
                      // 4. THEO DÕI: Chọn lứa tuổi
                      Posthog().capture(
                        eventName: 'home_age_group_selected',
                        properties: {
                          'age_group_id': group.id,
                          'age_group_name': group.groupName,
                        },
                      );
                      setState(() {
                        _selectedAgeGroupId = group.id;
                        _isListView = false;
                        _situationsFuture = _fetchSituationsByAgeGroup(
                          group.id,
                        );
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 100,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: isSelected ? Colors.cyan : Colors.transparent,
                          width: 2,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: Colors.cyan.withOpacity(0.1),
                                  blurRadius: 10,
                                ),
                              ]
                            : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: Colors.grey.shade100,
                            backgroundImage: group.urlImage != null
                                ? NetworkImage(group.urlImage!)
                                : null,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            group.groupName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected ? Colors.cyan : Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSectionTitleRow(double w) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: w * 0.05, vertical: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _selectedAgeGroupId != null
                ? "Tình huống đặc thù"
                : "Tình huống chung",
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: Icon(
              Icons.tune,
              color: (_isListView && _selectedAgeGroupId == null)
                  ? Colors.cyan
                  : Colors.blueGrey,
            ),
            onPressed: () {
              // 5. THEO DÕI: Chuyển đổi chế độ xem tình huống chung
              Posthog().capture(eventName: 'home_toggle_general_situations');
              setState(() {
                _isListView = !_isListView;
                _selectedAgeGroupId = null;
                _situationsFuture = _fetchSituationsByAgeGroup(null);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(double w) {
    return FutureBuilder<List<SituationVersion>>(
      future: _situationsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        final list = snapshot.data ?? [];
        if (list.isEmpty)
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text("Không có dữ liệu."),
            ),
          );

        if (_isListView) {
          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: list.length,
            itemBuilder: (context, index) => _buildListTile(list[index]),
          );
        }

        return _selectedAgeGroupId != null
            ? _buildHorizontalScroll(list, w)
            : _buildGrid(list, w);
      },
    );
  }

  Widget _buildHorizontalScroll(List<SituationVersion> list, double w) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: list.length,
        itemBuilder: (context, index) => _buildCard(list[index], w * 0.6, true),
      ),
    );
  }

  Widget _buildGrid(List<SituationVersion> list, double w) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        childAspectRatio: 1,
      ),
      itemCount: list.length,
      itemBuilder: (context, index) => _buildCard(list[index], null, false),
    );
  }

  Widget _buildCard(SituationVersion item, double? width, bool horizontal) {
    return GestureDetector(
      onTap: () {
        // 6. THEO DÕI: Xem chi tiết tình huống (Grid/Horizontal)
        Posthog().capture(
          eventName: 'home_situation_selected',
          properties: {
            'situation_id': item.versionId,
            'situation_title': item.versionTitle,
          },
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => InstructionScreen(situation: item),
          ),
        );
      },
      child: Container(
        width: width,
        margin: horizontal ? const EdgeInsets.only(right: 15) : null,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: DecorationImage(
            image: NetworkImage(item.imageUrl ?? ''),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
            ),
          ),
          padding: const EdgeInsets.all(12),
          alignment: Alignment.bottomCenter,
          child: Text(
            item.versionTitle,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildListTile(SituationVersion item) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.cyan.withOpacity(0.1)),
      ),
      child: ListTile(
        onTap: () {
          // 7. THEO DÕI: Xem chi tiết tình huống (List view)
          Posthog().capture(
            eventName: 'home_situation_selected',
            properties: {
              'situation_id': item.versionId,
              'situation_title': item.versionTitle,
            },
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => InstructionScreen(situation: item),
            ),
          );
        },
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE0F7FA),
          child: Icon(Icons.healing, color: Colors.cyan),
        ),
        title: Text(
          item.versionTitle,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      ),
    );
  }
}
