import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/category.dart';
import '../models/product.dart';
import '../models/transaction.dart' as app_models;
import '../models/transaction_detail.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('smart_store.db');
    return _database!;
  }

  // Tambahkan method initDatabase ini
  Future<void> initDatabase() async {
    await database;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path,
        version: 2, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        stock INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        image TEXT,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        total INTEGER NOT NULL,
        payment INTEGER NOT NULL,
        change INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transaction_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        qty INTEGER NOT NULL,
        price INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');

    // Insert sample categories
    await db.insert('categories', {'name': 'Laptop'});
    await db.insert('categories', {'name': 'Smartphone'});
    await db.insert('categories', {'name': 'TV'});
    await db.insert('categories', {'name': 'Aksesoris'});

    // Insert sample products
    await db.insert('products', {
      'name': 'ASUS ROG Zephyrus',
      'price': 15000000,
      'stock': 10,
      'category_id': 1,
      'image': null,
    });
    await db.insert('products', {
      'name': 'iPhone 15 Pro',
      'price': 18000000,
      'stock': 15,
      'category_id': 2,
      'image': null,
    });
    await db.insert('products', {
      'name': 'Samsung 4K TV 55"',
      'price': 7500000,
      'stock': 5,
      'category_id': 3,
      'image': null,
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add any migration if needed
    }
  }

  // Category CRUD
  Future<List<Category>> getCategories() async {
    final db = await database;
    final result = await db.query('categories');
    return result.map((json) => Category.fromMap(json)).toList();
  }

  Future<Category> getCategoryById(int id) async {
    final db = await database;
    final result =
        await db.query('categories', where: 'id = ?', whereArgs: [id]);
    return Category.fromMap(result.first);
  }

  Future<int> insertCategory(Category category) async {
    final db = await database;
    return await db.insert('categories', category.toMap());
  }

  // Product CRUD
  Future<List<Product>> getProducts({int? categoryId}) async {
    final db = await database;
    String sql = '''
      SELECT p.*, c.name as category_name 
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
    ''';

    if (categoryId != null) {
      sql += ' WHERE p.category_id = $categoryId';
    }

    final result = await db.rawQuery(sql);
    return result.map((json) => Product.fromMap(json)).toList();
  }

  Future<Product?> getProductById(int id) async {
    final db = await database;
    final result = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return Product.fromMap(result.first);
    }
    return null;
  }

  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap());
  }

  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update('products', product.toMap(),
        where: 'id = ?', whereArgs: [product.id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateStock(int productId, int newStock) async {
    final db = await database;
    return await db.update(
      'products',
      {'stock': newStock},
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  // Transaction CRUD
  Future<int> insertTransaction(app_models.Transaction transaction,
      List<TransactionDetail> details) async {
    final db = await database;
    int transactionId = 0;

    await db.transaction((txn) async {
      transactionId = await txn.insert('transactions', transaction.toMap());

      for (var detail in details) {
        detail.transactionId = transactionId;
        await txn.insert('transaction_details', detail.toMap());

        final products = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [detail.productId],
          limit: 1,
        );
        if (products.isNotEmpty) {
          final currentStock = products.first['stock'] as int;
          final newStock = currentStock - detail.qty;
          await txn.update(
            'products',
            {'stock': newStock},
            where: 'id = ?',
            whereArgs: [detail.productId],
          );
        }
      }
    });

    return transactionId;
  }

  Future<List<Map<String, dynamic>>> getTransactions(
      {DateTime? startDate, DateTime? endDate}) async {
    final db = await database;
    String query = '''
      SELECT t.*, COUNT(td.id) as item_count
      FROM transactions t
      LEFT JOIN transaction_details td ON t.id = td.transaction_id
    ''';

    List<dynamic> args = [];
    if (startDate != null && endDate != null) {
      query += ' WHERE date(t.date) BETWEEN date(?) AND date(?)';
      args = [startDate.toIso8601String(), endDate.toIso8601String()];
    }

    query += ' GROUP BY t.id ORDER BY t.date DESC';

    return await db.rawQuery(query, args);
  }

  Future<Map<String, dynamic>> getTransactionDetail(int transactionId) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT td.*, p.name as product_name
      FROM transaction_details td
      JOIN products p ON td.product_id = p.id
      WHERE td.transaction_id = ?
    ''', [transactionId]);

    return {'details': result};
  }
}