class SituationStep {
  final int stepId;
  final int versionId;
  final int stepOrder;
  final String stepDescription;
  final String? animationUrl;

  SituationStep({
    required this.stepId,
    required this.versionId,
    required this.stepOrder,
    required this.stepDescription,
    this.animationUrl,
  });

  factory SituationStep.fromJson(Map<String, dynamic> json) {
    return SituationStep(
      stepId: json['step_id'],
      versionId: json['version_id'],
      stepOrder: json['step_order'],
      stepDescription: json['step_description'] ?? json['instruction_text'] ?? '',
      animationUrl: json['animation_url'],
    );
  }
}