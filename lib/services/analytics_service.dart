import 'package:sqflite/sqflite.dart';
import '../database/db_helper.dart';

class AnalyticsService {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> getTotalProducts() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM products');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTotalTransactions() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('SELECT COUNT(*) as total FROM transactions');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTotalRevenue() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('SELECT SUM(total) as total FROM transactions');
    if (result.isNotEmpty && result.first['total'] != null) {
      return result.first['total'] as int;
    }
    return 0;
  }

  Future<List<Map<String, dynamic>>> getBestSellingProducts(int limit) async {
    final db = await _dbHelper.database;
    return await db.rawQuery('''
      SELECT p.id, p.name, SUM(td.qty) as total_sold, SUM(td.subtotal) as total_revenue
      FROM transaction_details td
      JOIN products p ON td.product_id = p.id
      GROUP BY p.id
      ORDER BY total_sold DESC
      LIMIT ?
    ''', [limit]);
  }

  Future<List<Map<String, dynamic>>> getCategorySales() async {
    final db = await _dbHelper.database;
    return await db.rawQuery('''
      SELECT c.name, SUM(td.qty) as total_sold, SUM(td.subtotal) as total_revenue
      FROM transaction_details td
      JOIN products p ON td.product_id = p.id
      JOIN categories c ON p.category_id = c.id
      GROUP BY c.id
      ORDER BY total_sold DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getDailySales(DateTime start, DateTime end) async {
    final db = await _dbHelper.database;
    return await db.rawQuery('''
      SELECT date(date) as sale_date, SUM(total) as daily_total, COUNT(*) as transaction_count
      FROM transactions
      WHERE date(date) BETWEEN date(?) AND date(?)
      GROUP BY date(date)
      ORDER BY sale_date
    ''', [start.toIso8601String(), end.toIso8601String()]);
  }
}