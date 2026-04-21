import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:diacritic/diacritic.dart';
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

  int? _selectedAgeGroupId;
  bool _isListView = false;

  @override
  void initState() {
    super.initState();
    _ageGroupsFuture = _fetchAgeGroups();
    _situationsFuture = _fetchSituationsByAgeGroup(null);
  }

  // ================= DATA =================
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

      List<int> ids =
      (pivotData as List).map((e) => e['version_id'] as int).toList();

      if (ids.isEmpty) return [];

      query = query.inFilter('version_id', ids);
    }

    final data = await query;
    return (data as List)
        .map((e) => SituationVersion.fromJson(e))
        .toList();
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
        List<SituationVersion> allItems =
        (data as List).map((e) => SituationVersion.fromJson(e)).toList();

        String cleanQuery = removeDiacritics(query.toLowerCase());

        return allItems.where((item) {
          return removeDiacritics(item.versionTitle.toLowerCase())
              .contains(cleanQuery);
        }).toList();
      });
    });
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FEFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(w),

              Padding(
                padding: EdgeInsets.symmetric(horizontal: w * 0.05),
                child: Text(
                  "Đối tượng",
                  style: TextStyle(
                      fontSize: w * 0.05, fontWeight: FontWeight.bold),
                ),
              ),

              _buildAgeGroupList(w),

              _buildSectionTitleRow(w),

              _isListView
                  ? _buildSituationList(w)
                  : _buildSituationGrid(w),

              SizedBox(height: h * 0.05),
            ],
          ),
        ),
      ),
    );
  }

  // ================= HEADER =================
  Widget _buildHeader(double w) {
    return Padding(
      padding: EdgeInsets.all(w * 0.05),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: w * 0.13,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(w * 0.04),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: TextField(
                controller: _searchController,
                onSubmitted: _handleSearch,
                decoration: InputDecoration(
                  hintText: "Tìm kiếm từ khóa sơ cứu...",
                  prefixIcon: const Icon(Icons.search, color: Colors.cyan),
                  border: InputBorder.none,
                  contentPadding:
                  EdgeInsets.symmetric(vertical: w * 0.04),
                ),
              ),
            ),
          ),
          SizedBox(width: w * 0.03),
          SizedBox(
            width: w * 0.15,
            child: const FittedBox(child: MapIconButton()),
          ),
        ],
      ),
    );
  }

  // ================= AGE GROUP =================
  Widget _buildAgeGroupList(double w) {
    return FutureBuilder<List<AgeGroup>>(
      future: _ageGroupsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return SizedBox(
            height: w * 0.3,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final groups = snapshot.data!;

        return SizedBox(
          height: w * 0.3,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: w * 0.03),
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              final isSelected = _selectedAgeGroupId == group.id;

              return Padding(
                padding: EdgeInsets.symmetric(horizontal: w * 0.02),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedAgeGroupId = group.id;
                      _isListView = false;
                      _situationsFuture =
                          _fetchSituationsByAgeGroup(group.id);
                    });
                  },
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(w * 0.01),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? Colors.cyan
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: w * 0.09,
                          backgroundColor: Colors.grey[200],
                          backgroundImage: group.urlImage != null
                              ? NetworkImage(group.urlImage!)
                              : null,
                          child: group.urlImage == null
                              ? const Icon(Icons.person,
                              color: Colors.grey)
                              : null,
                        ),
                      ),
                      SizedBox(height: w * 0.02),
                      Text(
                        group.groupName,
                        style: TextStyle(
                          fontSize: w * 0.03,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? Colors.cyan
                              : Colors.black87,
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
    );
  }

  // ================= TITLE =================
  Widget _buildSectionTitleRow(double w) {
    return Padding(
      padding:
      EdgeInsets.symmetric(horizontal: w * 0.05, vertical: w * 0.02),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _isListView ? "Tất cả tình huống" : "Tình trạng sơ cứu",
            style: TextStyle(
                fontSize: w * 0.045, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: Icon(Icons.tune,
                color: _isListView ? Colors.cyan : Colors.grey),
            onPressed: () {
              setState(() {
                _isListView = !_isListView;
                if (_isListView) {
                  _selectedAgeGroupId = null;
                  _situationsFuture =
                      _fetchSituationsByAgeGroup(null);
                }
              });
            },
          ),
        ],
      ),
    );
  }

  // ================= GRID =================
  Widget _buildSituationGrid(double w) {
    return FutureBuilder<List<SituationVersion>>(
      future: _situationsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final list = snapshot.data!;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(w * 0.05),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: w > 600 ? 3 : 2,
            crossAxisSpacing: w * 0.03,
            mainAxisSpacing: w * 0.03,
          ),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final item = list[index];

            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      InstructionScreen(situation: item),
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(w * 0.04),
                  image: DecorationImage(
                    image: NetworkImage(
                        item.imageUrl ??
                            'https://via.placeholder.com/150'),
                    fit: BoxFit.cover,
                  ),
                ),
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(w * 0.02),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(w * 0.04),
                    ),
                  ),
                  child: Text(
                    item.versionTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: w * 0.03,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ================= LIST =================
  Widget _buildSituationList(double w) {
    return FutureBuilder<List<SituationVersion>>(
      future: _situationsFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final list = snapshot.data!;

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: w * 0.05),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final item = list[index];

            return Card(
              margin: EdgeInsets.only(bottom: w * 0.03),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(w * 0.03),
                side: BorderSide(
                  color: Colors.cyan.withOpacity(0.1),
                ),
              ),
              child: ListTile(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        InstructionScreen(situation: item),
                  ),
                ),
                leading: Container(
                  padding: EdgeInsets.all(w * 0.02),
                  decoration: BoxDecoration(
                    color: Colors.cyan.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(w * 0.02),
                  ),
                  child: const Icon(Icons.healing, color: Colors.cyan),
                ),
                title: Text(
                  item.versionTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: w * 0.035,
                  ),
                ),
                trailing:
                const Icon(Icons.chevron_right, color: Colors.grey),
              ),
            );
          },
        );
      },
    );
  }
}