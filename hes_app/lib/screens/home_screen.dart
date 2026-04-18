import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:diacritic/diacritic.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/models/age_groups.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/screens/instruction_screen.dart';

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

  int? _selectedAgeGroupId;
  bool _isListView = false;

  @override
  void initState() {
    super.initState();
    _ageGroupsFuture = _fetchAgeGroups();
    _situationsFuture = _fetchSituationsByAgeGroup(null);
  }



  Future<List<AgeGroup>> _fetchAgeGroups() async {
    final data = await _supabase.from('age_groups').select();
    return (data as List).map((e) => AgeGroup.fromJson(e)).toList();
  }

  Future<List<SituationVersion>> _fetchSituationsByAgeGroup(int? ageGroupId) async {
    var query = _supabase.from('situation_versions').select('*, situations(*)');

    if (ageGroupId != null) {
      final pivotData = await _supabase
          .from('situation_version_age_groups')
          .select('version_id')
          .eq('age_group_id', ageGroupId);

      List<int> ids = (pivotData as List).map((e) => e['version_id'] as int).toList();
      if (ids.isEmpty) return [];
      query = query.inFilter('version_id', ids);
    }

    final data = await query;
    return (data as List).map((e) => SituationVersion.fromJson(e)).toList();
  }


  Future<void> _handleSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isListView = false;
        _selectedAgeGroupId = null;
        _situationsFuture = _fetchSituationsByAgeGroup(null);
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

        String cleanQuery = removeDiacritics(query.toLowerCase());

        return allItems.where((item) {
          String title = removeDiacritics(item.versionTitle.toLowerCase());
          return title.contains(cleanQuery);
        }).toList();
      });
    });
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FEFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSearchAndMapHeader(),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Text("Đối tượng", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              _buildAgeGroupHorizontalList(),
              _buildSectionTitleRow(),
              _isListView ? _buildVerticalSituationList() : _buildSituationGridWithImages(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // Header: Thanh tìm kiếm hiện đại + Nút Map
  Widget _buildSearchAndMapHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 55,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: TextField(
                controller: _searchController,
                onSubmitted: _handleSearch,
                decoration: InputDecoration(
                  hintText: "Tìm kiếm từ khóa sơ cứu...",
                  prefixIcon: const Icon(Icons.search, color: Colors.cyan),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        _searchController.clear();
                        _handleSearch("");
                      })
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.map_screen),
            child: Container(
              height: 55, width: 55,
              decoration: BoxDecoration(
                color: Colors.cyan,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [BoxShadow(color: Colors.cyan.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
              ),
              child: const Icon(Icons.map_outlined, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }

  // Danh sách AgeGroups (Giữ hình ảnh)
  Widget _buildAgeGroupHorizontalList() {
    return FutureBuilder<List<AgeGroup>>(
      future: _ageGroupsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(height: 115, child: Center(child: CircularProgressIndicator()));
        final groups = snapshot.data!;
        return SizedBox(
          height: 115,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              final isSelected = _selectedAgeGroupId == group.id;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedAgeGroupId = group.id;
                    _isListView = false;
                    _situationsFuture = _fetchSituationsByAgeGroup(group.id);
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: isSelected ? Colors.cyan : Colors.transparent, width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 35,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: group.urlImage != null ? NetworkImage(group.urlImage!) : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(group.groupName, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? Colors.cyan : Colors.black87)),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSectionTitleRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(_isListView ? "Tất cả tình huống" : "Tình trạng sơ cứu", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          IconButton(
            icon: Icon(Icons.tune, color: _isListView ? Colors.cyan : Colors.grey),
            onPressed: () {
              setState(() {
                _isListView = !_isListView;
                if (_isListView) {
                  _selectedAgeGroupId = null;
                  _situationsFuture = _fetchSituationsByAgeGroup(null);
                }
              });
            },
          ),
        ],
      ),
    );
  }


  Widget _buildSituationGridWithImages() {
    return FutureBuilder<List<SituationVersion>>(
      future: _situationsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final list = snapshot.data!;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 15,
          ),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final item = list[index];
            return GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => InstructionScreen(situation: item))),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  image: DecorationImage(
                    image: NetworkImage(item.imageUrl ?? 'https://via.placeholder.com/150'),
                    fit: BoxFit.cover,
                  ),
                ),
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.vertical(bottom: Radius.circular(15))),
                  child: Text(item.versionTitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            );
          },
        );
      },
    );
  }


  Widget _buildVerticalSituationList() {
    return FutureBuilder<List<SituationVersion>>(
      future: _situationsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final list = snapshot.data!;
        if (list.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("Không tìm thấy kết quả phù hợp.")));
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final item = list[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.cyan.withOpacity(0.1))),
              child: ListTile(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => InstructionScreen(situation: item))),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.cyan.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.healing, color: Colors.cyan),
                ),
                title: Text(item.versionTitle, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                trailing: const Icon(Icons.chevron_right, color: Colors.grey),
              ),
            );
          },
        );
      },
    );
  }
}