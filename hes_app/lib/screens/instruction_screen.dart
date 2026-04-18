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
    // Tải danh sách các bước sơ cứu dựa trên version_id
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
        title: Text(
          widget.situation.versionTitle,
          style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Media Header (Video/Animation placeholder)
            _buildMediaHeader(),

            // 2. Section: NÊN (Các bước sơ cứu)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Text(
                "Các Bước",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.cyan),
              ),
            ),

            FutureBuilder<List<SituationStep>>(
              future: _stepsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: CircularProgressIndicator(),
                  ));
                }

                final steps = snapshot.data ?? [];
                if (steps.isEmpty) return const SizedBox.shrink();

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  itemCount: steps.length,
                  itemBuilder: (context, index) => _buildStepItem(steps[index]),
                );
              },
            ),

            // 3. Section: KHÔNG NÊN (Cảnh báo từ warning_notes)
            if (widget.situation.warningNotes != null && widget.situation.warningNotes!.isNotEmpty)
              _buildWarningSection(widget.situation.warningNotes!),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Header chứa hình ảnh minh họa hoặc nút Play Video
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
              child: Image.network(
                widget.situation.imageUrl!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (context, error, stackTrace) =>
                const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
              ),
            ),
          // Nút Play giả lập
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
            child: const Icon(Icons.play_arrow_rounded, size: 50, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // Widget hiển thị từng bước sơ cứu (Phần NÊN)
  Widget _buildStepItem(SituationStep step) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: const BoxDecoration(color: Colors.cyan, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text("${step.stepOrder}",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("BƯỚC ${step.stepOrder}",
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(
                    step.stepDescription, // Nội dung chi tiết lấy từ DB
                    style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget hiển thị lời khuyên KHÔNG NÊN
  Widget _buildWarningSection(String notes) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Không nên",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.redAccent),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.redAccent.withOpacity(0.15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.block_flipped, color: Colors.redAccent, size: 28),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(
                    notes,
                    style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}