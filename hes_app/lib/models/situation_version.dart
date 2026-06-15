import 'package:diacritic/diacritic.dart';

class SituationVersion {
  final int versionId;
  final int? situationId; // Quan trọng để lấy Quiz
  final String versionTitle;
  final String? warningNotes;
  final String? immediateActions;
  final String? imageUrl;
  final String? videoUrl;
  final String? titleRoot;
  final String? resource; // Nguồn tham khảo từ DB

  SituationVersion({
    required this.versionId,
    this.situationId,
    required this.versionTitle,
    this.imageUrl,
    this.videoUrl,
    this.warningNotes,
    this.immediateActions,
    this.titleRoot,
    this.resource,
  });

  factory SituationVersion.fromJson(Map<String, dynamic> json) {
    final rootData = json['situations'] as Map<String, dynamic>?;

    return SituationVersion(
      versionId: json['version_id'],
      situationId: json['situation_id'],
      versionTitle: json['version_title'] ?? "",
      warningNotes: json['warning_notes'],
      immediateActions: json['immediate_actions'],
      imageUrl: json['image_url'],
      videoUrl: json['video_url'],
      titleRoot: rootData != null ? rootData['title'] : null,
      resource: json['resource'],
    );
  }

  String get searchableTitle => removeDiacritics(versionTitle.toLowerCase());
}
