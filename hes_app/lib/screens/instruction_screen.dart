import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/models/situation_step.dart';

class InstructionScreen extends StatefulWidget {
  final SituationVersion situation;

  const InstructionScreen({super.key, required this.situation});

  @override
  State<InstructionScreen> createState() => _InstructionScreenState();
}

class _InstructionScreenState extends State<InstructionScreen> {
  final _supabase = Supabase.instance.client;
  late Future<List<SituationStep>> _stepsFuture;

  @override
  void initState() {
    super.initState();
    _stepsFuture = _fetchSteps();
  }

  Future<List<SituationStep>> _fetchSteps() async {
    final data = await _supabase
        .from('situation_steps')
        .select()
        .eq('version_id', widget.situation.versionId)
        .order('step_order', ascending: true);

    return (data as List).map((e) => SituationStep.fromJson(e)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FEFF),
      appBar: AppBar(
        title: Text(widget.situation.versionTitle,
            style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMediaHeader(),

            // NÚT DANH SÁCH DUY NHẤT CHỨA TẤT CẢ CÁC BƯỚC
            _buildSingleExpansionList(),

            const SizedBox(height: 10),

            // PHẦN NÊN LÀM
            if (widget.situation.immediateActions != null && widget.situation.immediateActions!.isNotEmpty)
              _buildInfoBox(
                title: "Nên làm",
                content: widget.situation.immediateActions!,
                color: Colors.cyan,
                icon: Icons.check_circle_outline,
              ),

            // PHẦN KHÔNG NÊN
            if (widget.situation.warningNotes != null && widget.situation.warningNotes!.isNotEmpty)
              _buildInfoBox(
                title: "Không nên",
                content: widget.situation.warningNotes!,
                color: Colors.redAccent,
                icon: Icons.block_flipped,
              ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Widget hiển thị Media
  Widget _buildMediaHeader() {
    return Container(
      height: 220,
      width: double.infinity,
      margin: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.situation.imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.network(widget.situation.imageUrl!,
                  fit: BoxFit.cover, width: double.infinity, height: double.infinity),
            ),
          const Icon(Icons.play_circle_fill, size: 60, color: Colors.white70),
        ],
      ),
    );
  }

  // NÚT DANH SÁCH DUY NHẤT
  Widget _buildSingleExpansionList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.cyan.withOpacity(0.3)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5)],
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            leading: const Icon(Icons.format_list_bulleted_rounded, color: Colors.cyan),
            title: const Text(
              "Quy trình thực hiện chi tiết",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
            ),
            children: [
              FutureBuilder<List<SituationStep>>(
                future: _stepsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: CircularProgressIndicator(),
                    );
                  }
                  final steps = snapshot.data ?? [];
                  if (steps.isEmpty) return const SizedBox.shrink();

                  return Padding(
                    padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
                    child: Column(
                      children: steps.map((step) => _buildStepRow(step)).toList(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Hàng hiển thị nội dung từng bước bên trong nút danh sách
  Widget _buildStepRow(SituationStep step) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${step.stepOrder}. ",
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.cyan, fontSize: 15),
          ),
          Expanded(
            child: Text(
              step.stepDescription,
              style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }

  // Widget dùng chung cho NÊN và KHÔNG NÊN
  Widget _buildInfoBox({required String title, required String content, required Color color, required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 10, 15, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 5, bottom: 8),
            child: Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: color.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(content, style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.black87)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}