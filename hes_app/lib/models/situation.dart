class Situation {
  final int situationId;
  final String title;
  final String? description;
  final String? keywords;

  Situation({
    required this.situationId,
    required this.title,
    this.description,
    this.keywords,
  });

  factory Situation.fromJson(Map<String, dynamic> json) {
    return Situation(
      situationId: json['situation_id'],
      title: json['title'] ?? '',
      description: json['description'],
      keywords: json['keywords'],
    );
  }
}
