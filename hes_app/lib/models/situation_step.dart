class SituationStep {
  final int stepId;
  final int versionId;
  final int stepOrder;
  final String stepDescription;
  final String? animationUrl;
  final String? imageUrl;

  SituationStep({
    required this.stepId,
    required this.versionId,
    required this.stepOrder,
    required this.stepDescription,
    this.animationUrl,
    this.imageUrl,
  });

  factory SituationStep.fromJson(Map<String, dynamic> json) {
    return SituationStep(
      stepId: json['step_id'],
      versionId: json['version_id'],
      stepOrder: json['step_order'],
      stepDescription: json['step_description'] ?? json['instruction_text'] ?? '',
      animationUrl: json['animation_url'],
      imageUrl: json['image_url'],
    );
  }
}
