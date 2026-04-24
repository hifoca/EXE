import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:hes_app/models/situation_version.dart';
import 'package:hes_app/models/situation_step.dart';
import 'package:flutter/services.dart';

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

    if (widget.situation.videoUrl != null) {
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(widget.situation.videoUrl!),
      )
        ..initialize().then((_) {
          setState(() {});
          _videoController!.play(); // ✅ auto play
        });
    }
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
            _buildSingleExpansionList(),
            const SizedBox(height: 10),

            // Mục NÊN LÀM - Màu Cyan/Xanh dương
            if (widget.situation.immediateActions != null &&
                widget.situation.immediateActions!.isNotEmpty)
              _buildInfoBox(
                title: "NÊN",
                content: widget.situation.immediateActions!,
                color: Colors.teal, // Màu xanh đậm hơn để dễ đọc chữ
                icon: Icons.thumb_up_alt_rounded,
              ),

            // Mục KHÔNG NÊN - Màu Đỏ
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

  // CẬP NHẬT: Widget hiển thị hộp thông tin với tiêu đề bôi đậm và màu sắc


  // ================= VIDEO / IMAGE =================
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
            ? _InlineVideoPlayer(
          controller: _videoController!,
          width: w,
        )
            : widget.situation.imageUrl != null
            ? Image.network(widget.situation.imageUrl!,
            fit: BoxFit.cover)
            : const Center(child: Icon(Icons.image)),
      ),
    );
  }

  // ================= QUY TRÌNH CHI TIẾT =================
  Widget _buildSingleExpansionList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: ExpansionTile(
        // Thay đổi icon hoặc style nếu muốn ở đây
        leading: const Icon(Icons.format_list_numbered, color: Colors.cyan),
        title: const Text(
          "Quy trình thực hiện chi tiết",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        children: [
          FutureBuilder<List<SituationStep>>(
            future: _stepsFuture,
            builder: (context, snapshot) {
              // 1. Trạng thái đang tải dữ liệu
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                );
              }

              final steps = snapshot.data ?? [];

              // 2. Nếu không có dữ liệu (danh sách rỗng)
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
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // 3. Nếu có dữ liệu, hiển thị danh sách các bước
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
        // Thêm chút bóng đổ cho các bước nhìn chuyên nghiệp hơn
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: const BoxDecoration(
              color: Colors.cyan,
              shape: BoxShape.circle,
            ),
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

  Widget _buildInfoBox(
      {required String title,
        required String content,
        required Color color,
        required IconData icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08), // Màu nền nhẹ theo tông chủ đạo
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3)), // Viền nhẹ
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold, // Bôi đậm tối đa
                    fontSize: 16,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 32), // Thụt lề để thẳng hàng với text tiêu đề
              child: Text(
                content,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 14,
                  height: 1.5, // Giúp các dòng chữ dễ đọc hơn
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  }

// ================= FULL SCREEN PAGE =================
class FullScreenVideo extends StatefulWidget {
  final VideoPlayerController controller;

  const FullScreenVideo({super.key, required this.controller});

  @override
  State<FullScreenVideo> createState() => _FullScreenVideoState();
}

class _FullScreenVideoState extends State<FullScreenVideo> {
  bool _showControls = true;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();

    // xoay ngang
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _hideControls();
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    super.dispose();
  }

  void _hideControls() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) _hideControls();
  }

  void _seekRelative(int seconds) {
    final controller = widget.controller;
    final current = controller.value.position;
    final max = controller.value.duration;

    Duration newPos = current + Duration(seconds: seconds);

    if (newPos > max) newPos = max;
    if (newPos < Duration.zero) newPos = Duration.zero;

    controller.seekTo(newPos);
  }

  String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}";
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // VIDEO
          Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),

          // DOUBLE TAP LEFT (rewind)
          Positioned.fill(
            right: MediaQuery.of(context).size.width / 2,
            child: GestureDetector(
              onDoubleTap: () => _seekRelative(-10),
            ),
          ),

          // DOUBLE TAP RIGHT (forward)
          Positioned.fill(
            left: MediaQuery.of(context).size.width / 2,
            child: GestureDetector(
              onDoubleTap: () => _seekRelative(10),
            ),
          ),

          // TAP show/hide controls
          GestureDetector(
            onTap: _toggleControls,
          ),

          if (_showControls) ...[
            // play pause center
            Center(
              child: IconButton(
                iconSize: 70,
                color: Colors.white,
                icon: Icon(
                  controller.value.isPlaying
                      ? Icons.pause_circle
                      : Icons.play_circle,
                ),
                onPressed: () {
                  setState(() {
                    controller.value.isPlaying
                        ? controller.pause()
                        : controller.play();
                  });
                },
              ),
            ),

            // bottom bar
            Positioned(
              bottom: 10,
              left: 10,
              right: 10,
              child: Column(
                children: [
                  VideoProgressIndicator(
                    controller,
                    allowScrubbing: true,
                    colors: VideoProgressColors(
                      playedColor: Colors.red,
                      bufferedColor: Colors.white54,
                      backgroundColor: Colors.white24,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Row(
                    children: [
                      Text(
                        "${_format(controller.value.position)} / ${_format(controller.value.duration)}",
                        style: const TextStyle(color: Colors.white),
                      ),

                      const Spacer(),

                      // volume
                      IconButton(
                        icon: Icon(
                          _isMuted
                              ? Icons.volume_off
                              : Icons.volume_up,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            _isMuted = !_isMuted;
                            controller.setVolume(_isMuted ? 0 : 1);
                          });
                        },
                      ),

                      // exit fullscreen (👉 góc phải dưới giống YouTube)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.fullscreen_exit,
                              color: Colors.white),
                          onPressed: () {
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ]
        ],
      ),
    );
  }
}


class _InlineVideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;
  final double width;

  const _InlineVideoPlayer({
    required this.controller,
    required this.width,
  });

  @override
  State<_InlineVideoPlayer> createState() => _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<_InlineVideoPlayer> {
  bool _showControls = true;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _hideControls();
  }

  void _hideControls() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _hideControls();
  }

  void _seekRelative(int seconds) {
    final controller = widget.controller;
    final current = controller.value.position;
    final max = controller.value.duration;

    Duration newPos = current + Duration(seconds: seconds);

    if (newPos > max) newPos = max;
    if (newPos < Duration.zero) newPos = Duration.zero;

    controller.seekTo(newPos);
  }

  String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return "${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}";
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return Stack(
      children: [
        // VIDEO
        Center(
          child: AspectRatio(
            aspectRatio: c.value.aspectRatio,
            child: VideoPlayer(c),
          ),
        ),

        // DOUBLE TAP LEFT
        Positioned.fill(
          right: MediaQuery.of(context).size.width / 2,
          child: GestureDetector(
            onDoubleTap: () => _seekRelative(-10),
          ),
        ),

        // DOUBLE TAP RIGHT
        Positioned.fill(
          left: MediaQuery.of(context).size.width / 2,
          child: GestureDetector(
            onDoubleTap: () => _seekRelative(10),
          ),
        ),

        // TAP SHOW/HIDE
        GestureDetector(
          onTap: _toggleControls,
        ),

        if (_showControls) ...[
          // PLAY CENTER
          Center(
            child: IconButton(
              iconSize: 60,
              color: Colors.white,
              icon: Icon(
                c.value.isPlaying
                    ? Icons.pause_circle
                    : Icons.play_circle,
              ),
              onPressed: () {
                setState(() {
                  c.value.isPlaying ? c.pause() : c.play();
                });
              },
            ),
          ),

          // BOTTOM BAR
          Positioned(
            bottom: 10,
            left: 10,
            right: 10,
            child: Column(
              children: [
                VideoProgressIndicator(
                  c,
                  allowScrubbing: true,
                  colors: VideoProgressColors(
                    playedColor: Colors.red,
                    bufferedColor: Colors.white54,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      "${_format(c.value.position)} / ${_format(c.value.duration)}",
                      style: const TextStyle(color: Colors.white),
                    ),
                    const Spacer(),

                    // VOLUME
                    IconButton(
                      icon: Icon(
                        _isMuted
                            ? Icons.volume_off
                            : Icons.volume_up,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _isMuted = !_isMuted;
                          c.setVolume(_isMuted ? 0 : 1);
                        });
                      },
                    ),

                    // FULLSCREEN
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.fullscreen,
                            color: Colors.white),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FullScreenVideo(
                                controller: c,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ]
      ],
    );
  }
}