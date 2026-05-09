import 'package:flutter/material.dart';
import '../services/analytics_service.dart';
import '../widgets/rupiah_formatter.dart';
import '../widgets/chart_widget.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AnalyticsService _analyticsService = AnalyticsService();

  int _totalProducts = 0;
  int _totalTransactions = 0;
  int _totalRevenue = 0;
  List<Map<String, dynamic>> _bestSellingProducts = [];
  List<Map<String, dynamic>> _categorySales = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final products = await _analyticsService.getTotalProducts();
    final transactions = await _analyticsService.getTotalTransactions();
    final revenue = await _analyticsService.getTotalRevenue();
    final bestSelling = await _analyticsService.getBestSellingProducts(5);
    final categorySales = await _analyticsService.getCategorySales();

    setState(() {
      _totalProducts = products;
      _totalTransactions = transactions;
      _totalRevenue = revenue;
      _bestSellingProducts = bestSelling;
      _categorySales = categorySales;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Summary cards
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard(
                      title: 'Total Produk',
                      value: _totalProducts.toString(),
                      icon: Icons.inventory,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildSummaryCard(
                      title: 'Total Transaksi',
                      value: _totalTransactions.toString(),
                      icon: Icons.receipt,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSummaryCard(
                title: 'Total Pendapatan',
                value: RupiahFormatter.format(_totalRevenue),
                icon: Icons.money,
                color: Colors.orange,
              ),
              const SizedBox(height: 24),

              // Best selling products
              Card(
                elevation: 4,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Produk Terlaris',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      if (_bestSellingProducts.isEmpty)
                        const Center(child: Text('Belum ada data penjualan'))
                      else
                        BarChartWidget(
                          data: _bestSellingProducts
                              .map((p) => {
                                    'name': p['name'],
                                    'total_sold': p['total_sold'],
                                  })
                              .toList(),
                          title: '5 Produk Terlaris',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Category sales chart
              Card(
                elevation: 4,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Penjualan per Kategori',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      if (_categorySales.isEmpty)
                        const Center(child: Text('Belum ada data penjualan'))
                      else
                        PieChartWidget(
                          data: _categorySales
                              .map((c) => {
                                    'name': c['name'],
                                    'total_sold': c['total_sold'],
                                  })
                              .toList(),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required MaterialColor color,
  }) {
    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color.shade400, color.shade700],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
