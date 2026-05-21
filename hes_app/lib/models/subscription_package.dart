class SubscriptionPackage {
  final int packageId;
  final String packageName;
  final double price;
  final int durationMonths;
  final String? description;

  SubscriptionPackage({
    required this.packageId,
    required this.packageName,
    required this.price,
    required this.durationMonths,
    this.description,
  });

  factory SubscriptionPackage.fromJson(Map<String, dynamic> json) {
    return SubscriptionPackage(
      packageId: json['package_id'],
      packageName: json['package_name'],
      price: double.parse(json['price'].toString()),
      durationMonths: json['duration_months'],
      description: json['description'],
    );
  }
}
