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

            if (widget.situation.immediateActions != null &&
                widget.situation.immediateActions!.isNotEmpty)
              _buildInfoBox(
                title: "Nên làm",
                content: widget.situation.immediateActions!,
                color: Colors.cyan,
                icon: Icons.check_circle_outline,
              ),

            if (widget.situation.warningNotes != null &&
                widget.situation.warningNotes!.isNotEmpty)
              _buildInfoBox(
                title: "Không nên",
                content: widget.situation.warningNotes!,
                color: Colors.redAccent,
                icon: Icons.block,
              ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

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

  // ================= FULLSCREEN =================
  Widget _buildSingleExpansionList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: ExpansionTile(
        title: const Text("Quy trình thực hiện chi tiết"),
        children: [
          FutureBuilder<List<SituationStep>>(
            future: _stepsFuture,
            builder: (context, snapshot) {
              final steps = snapshot.data ?? [];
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
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Text("${step.stepOrder}. "),
          Expanded(child: Text(step.stepDescription)),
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
      padding: const EdgeInsets.all(15),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(content)),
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