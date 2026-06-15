import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/models/situation_step.dart';
import 'package:url_launcher/url_launcher.dart';

class InstructionScreen extends StatefulWidget {
  final SituationVersion situation;

  const InstructionScreen({super.key, required this.situation});

  @override
  State<InstructionScreen> createState() => _InstructionScreenState();
}

class _InstructionScreenState extends State<InstructionScreen> {
  final _supabase = Supabase.instance.client;
  late Future<List<SituationStep>> _stepsFuture;
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    _stepsFuture = _fetchSteps();

    if (widget.situation.videoUrl != null && widget.situation.videoUrl!.isNotEmpty) {
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(widget.situation.videoUrl!),
      )
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
            _videoController!.play();
          }
        });
    }

    Posthog().capture(
      eventName: 'instruction_viewed',
      properties: {
        'situation_id': widget.situation.versionId,
        'situation_title': widget.situation.versionTitle,
        'has_video': widget.situation.videoUrl != null,
      },
    );
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<List<SituationStep>> _fetchSteps() async {
    final data = await _supabase
        .from('situation_steps')
        .select()
        .eq('version_id', widget.situation.versionId)
        .order('step_order', ascending: true);

    return (data as List).map((e) => SituationStep.fromJson(e)).toList();
  }

  Future<void> _launchResource(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return;

    final Uri uri = Uri.parse(cleanUrl);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        debugPrint('Không thể mở URL: $cleanUrl');
      }
    } catch (e) {
      debugPrint('Lỗi mở URL: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FEFF),
      appBar: AppBar(
        title: Text(
          widget.situation.versionTitle,
          style: TextStyle(
            color: Colors.black,
            fontSize: w * 0.045,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildMediaHeader(w),

            // HIỂN THỊ CÁC LINK NGUỒN XÁC THỰC
            if (widget.situation.resource != null && widget.situation.resource!.isNotEmpty)
              _buildQuickSourceLinks(w),

            _buildSingleExpansionList(),
            const SizedBox(height: 10),

            if (widget.situation.immediateActions != null &&
                widget.situation.immediateActions!.isNotEmpty)
              _buildInfoBox(
                title: "NÊN",
                content: widget.situation.immediateActions!,
                color: Colors.teal,
                icon: Icons.thumb_up_alt_rounded,
              ),

            if (widget.situation.warningNotes != null &&
                widget.situation.warningNotes!.isNotEmpty)
              _buildInfoBox(
                title: "KHÔNG NÊN",
                content: widget.situation.warningNotes!,
                color: Colors.redAccent,
                icon: Icons.warning_amber_rounded,
              ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSourceLinks(double w) {
    final links = widget.situation.resource!
        .split(RegExp(r'[,\s\n;]+'))
        .where((link) => link.trim().isNotEmpty)
        .toList();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: w * 0.05, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user_outlined, size: 16, color: Colors.blue),
              const SizedBox(width: 8),
              const Text(
                "Nguồn xác thực y khoa:",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: links.map((link) {
              String display = link.trim();
              if (display.length > 30) {
                display = "${display.substring(0, 27)}...";
              }
              return GestureDetector(
                onTap: () => _launchResource(link.trim()),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blue.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.link, size: 14, color: Colors.blue),
                      const SizedBox(width: 6),
                      Text(
                        display,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaHeader(double w) {
    return Container(
      height: w * 0.55,
      width: double.infinity,
      margin: EdgeInsets.all(w * 0.04),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(w * 0.04),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(w * 0.04),
        child: _videoController != null &&
            _videoController!.value.isInitialized
            ? AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: VideoPlayer(_videoController!),
              )
            : widget.situation.imageUrl != null
            ? Image.network(widget.situation.imageUrl!, fit: BoxFit.cover)
            : const Center(child: Icon(Icons.image, color: Colors.white)),
      ),
    );
  }

  Widget _buildSingleExpansionList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: ExpansionTile(
        leading: const Icon(Icons.format_list_numbered, color: Colors.cyan),
        title: const Text(
          "Quy trình thực hiện chi tiết",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        initiallyExpanded: true,
        children: [
          FutureBuilder<List<SituationStep>>(
            future: _stepsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                );
              }
              final steps = snapshot.data ?? [];
              if (steps.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                  child: Column(
                    children: [
                      Icon(Icons.update_disabled_rounded, color: Colors.grey.shade400, size: 40),
                      const SizedBox(height: 10),
                      Text(
                        "Thông tin đang được cập nhật...",
                        style: TextStyle(color: Colors.grey.shade600, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: steps.map((s) => _buildStepRow(s)).toList(),
              );
            },
          )
        ],
      ),
    );
  }

  Widget _buildStepRow(SituationStep step) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: const BoxDecoration(color: Colors.cyan, shape: BoxShape.circle),
            child: Text(
              "${step.stepOrder}",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              step.stepDescription,
              style: const TextStyle(fontSize: 14, height: 1.4, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox({required String title, required String content, required Color color, required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 32),
              child: Text(content, style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.5)),
            ),
          ],
        ),
      ),
    );
  }
}
