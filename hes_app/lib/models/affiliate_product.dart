class AffiliateProduct {
  final int productId;
  final String productName;
  final String? description;
  final String? imageUrl;
  final String affiliateLink;
  final DateTime createdAt;

  AffiliateProduct({
    required this.productId,
    required this.productName,
    this.description,
    this.imageUrl,
    required this.affiliateLink,
    required this.createdAt,
  });

  factory AffiliateProduct.fromJson(Map<String, dynamic> json) {
    return AffiliateProduct(
      productId: json['product_id'],
      productName: json['product_name'],
      description: json['description'],
      imageUrl: json['image_url'],
      affiliateLink: json['affiliate_link'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
