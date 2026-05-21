import 'package:diacritic/diacritic.dart';

class SituationVersion {
  final int versionId;
  final String versionTitle;
  final String? warningNotes;
  final String? immediateActions;
  final String? imageUrl;
  final String? videoUrl;
  final String? titleRoot;
  final bool isPremium; // Thêm trường này từ DB

  SituationVersion({
    required this.versionId,
    required this.versionTitle,
    this.imageUrl,
    this.videoUrl,
    this.warningNotes,
    this.immediateActions,
    this.titleRoot,
    this.isPremium = false,
  });

  factory SituationVersion.fromJson(Map<String, dynamic> json) {
    final rootData = json['situations'] as Map<String, dynamic>?;

    return SituationVersion(
      versionId: json['version_id'],
      versionTitle: json['version_title'] ?? "",
      warningNotes: json['warning_notes'],
      immediateActions: json['immediate_actions'],
      imageUrl: json['image_url'],
      videoUrl: json['video_url'],
      isPremium: json['is_premium'] ?? false,
      titleRoot: rootData != null ? rootData['title'] : null,
    );
  }

  String get searchableTitle => removeDiacritics(versionTitle.toLowerCase());
}
