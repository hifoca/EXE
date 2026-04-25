class AgeGroup {
  final int id;
  final String groupName;
  final String? urlImage;
  final String? description;

  AgeGroup({required this.id, required this.groupName, this.urlImage, this.description});

  factory AgeGroup.fromJson(Map<String, dynamic> json) {
    return AgeGroup(
      id: json['age_group_id'],
      groupName: json['group_name'],
      urlImage: json['url_image'],
      description: json['description'],
    );
  }
}