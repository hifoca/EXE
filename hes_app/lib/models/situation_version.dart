import 'package:diacritic/diacritic.dart';

class SituationVersion {
  final int versionId;
  final String versionTitle;
  final String? imageUrl;
  final String? titleRoot;

  SituationVersion({
    required this.versionId,
    required this.versionTitle,
    this.imageUrl,
    this.titleRoot,
  });

  factory SituationVersion.fromJson(Map<String, dynamic> json) {

    final rootData = json['situations'] as Map<String, dynamic>?;

    return SituationVersion(
      versionId: json['version_id'],
      versionTitle: json['version_title'] ?? "",
      imageUrl: json['image_url'],
      titleRoot: rootData != null ? rootData['title'] : null,
    );
  }

  String get searchableTitle => removeDiacritics(versionTitle.toLowerCase());
}