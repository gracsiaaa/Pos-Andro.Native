class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.productCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final String slug;
  final String? description;
  final int productCount;
  final String createdAt;
  final String updatedAt;

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id']! as int,
      name: map['name']! as String,
      slug: map['slug']! as String,
      description: map['description'] as String?,
      productCount: (map['product_count'] as int?) ?? 0,
      createdAt: map['created_at']! as String,
      updatedAt: map['updated_at']! as String,
    );
  }
}
