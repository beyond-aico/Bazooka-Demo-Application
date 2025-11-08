class Product {
  final String id;
  final String section;
  final String name;
  final String description;
  final double price;
  final String imageUrl;

  const Product({
    required this.id,
    required this.section,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
  });

  factory Product.fromJson(Map<String, dynamic> json, String id) {
    return Product(
      id: id, // بناخده من doc.id من Firestore
      section: json['category'] as String? ?? 'Unknown Section',
      name: json['title'] as String? ?? 'Unknown Item',
      description: json['description'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
imageUrl: (json['imageUrl1'] ?? json['imageUrl']) as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category': section,
      'title': name,
      'description': description,
      'price': price,
      'imageUrl1': imageUrl, // تعديل هنا
    };
  }

  Product copyWith({
    String? id,
    String? section,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
  }) {
    return Product(
      id: id ?? this.id,
      section: section ?? this.section,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
