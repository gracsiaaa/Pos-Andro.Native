import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:sqflite/sqflite.dart';

class CategoryRepository {
  Future<List<CategoryModel>> getAll(DatabaseExecutor db) async {
    final rows = await db.rawQuery('''
SELECT c.*, COUNT(p.id) AS product_count
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
GROUP BY c.id
ORDER BY c.name ASC
''');
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel?> findById(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery(
      '''
SELECT c.*, COUNT(p.id) AS product_count
FROM categories c
LEFT JOIN products p ON p.category_id = c.id
WHERE c.id = ?
GROUP BY c.id
LIMIT 1
''',
      [id],
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromMap(rows.first);
  }

  Future<int> countProducts(DatabaseExecutor db, int categoryId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM products WHERE category_id = ?',
      [categoryId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<int> create(
    DatabaseExecutor db, {
    required String name,
    required String slug,
    String? description,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('categories', {
      'name': name,
      'slug': slug,
      'description': description,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> update(
    DatabaseExecutor db, {
    required int id,
    required String name,
    required String slug,
    String? description,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    await db.update(
      'categories',
      {
        'name': name,
        'slug': slug,
        'description': description,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> existsSlug(
    DatabaseExecutor db,
    String slug, {
    int? excludeId,
  }) async {
    final rows = await db.rawQuery(
      excludeId == null
          ? 'SELECT COUNT(*) FROM categories WHERE slug = ?'
          : 'SELECT COUNT(*) FROM categories WHERE slug = ? AND id != ?',
      excludeId == null ? [slug] : [slug, excludeId],
    );
    return (Sqflite.firstIntValue(rows) ?? 0) > 0;
  }

  Future<void> delete(DatabaseExecutor db, int id) async {
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
