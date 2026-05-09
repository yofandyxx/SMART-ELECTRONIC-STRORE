import 'package:flutter/material.dart';
import '../services/analytics_service.dart';
import '../widgets/rupiah_formatter.dart';
import '../widgets/chart_widget.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final AnalyticsService _analyticsService = AnalyticsService();

  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime.now();

  int _totalRevenue = 0;
  int _totalTransactions = 0;
  List<Map<String, dynamic>> _dailySales = [];
  List<Map<String, dynamic>> _bestSellingProducts = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    final dailySales =
        await _analyticsService.getDailySales(_startDate, _endDate);
    final bestSelling = await _analyticsService.getBestSellingProducts(5);

    // Filter revenue and transactions by date range
    int filteredRevenue = 0;
    int filteredTransactions = 0;
    for (var sale in dailySales) {
      filteredRevenue += sale['daily_total'] as int;
      filteredTransactions += sale['transaction_count'] as int;
    }

    if (!mounted) return;
    setState(() {
      _totalRevenue = filteredRevenue;
      _totalTransactions = filteredTransactions;
      _dailySales = dailySales;
      _bestSellingProducts = bestSelling;
    });
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      await _loadReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt),
            onPressed: _selectDateRange,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadReport,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Date range display
              Card(
                child: ListTile(
                  leading: const Icon(Icons.date_range),
                  title: Text(
                      '${_startDate.toString().substring(0, 10)} - ${_endDate.toString().substring(0, 10)}'),
                  trailing: const Icon(Icons.edit),
                  onTap: _selectDateRange,
                ),
              ),
              const SizedBox(height: 16),

              // Summary
              Card(
                elevation: 4,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            const Text('Total Pendapatan',
                                style: TextStyle(color: Colors.grey)),
                            const SizedBox(height: 8),
                            Text(
                              RupiahFormatter.format(_totalRevenue),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 40,
                        width: 1,
                        color: Colors.grey[300],
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text('Total Transaksi',
                                style: TextStyle(color: Colors.grey)),
                            const SizedBox(height: 8),
                            Text(
                              _totalTransactions.toString(),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Daily sales chart
              if (_dailySales.isNotEmpty)
                Card(
                  elevation: 4,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Grafik Penjualan Harian',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 250,
                          child: BarChartWidget(
                            data: _dailySales
                                .map((s) => {
                                      'name': (s['sale_date'] as String)
                                          .substring(8, 10),
                                      'total_sold': s['daily_total'],
                                    })
                                .toList(),
                            title: 'Pendapatan per Hari',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),

              // Best selling products
              Card(
                elevation: 4,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '5 Produk Terlaris',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      if (_bestSellingProducts.isEmpty)
                        const Center(child: Text('Belum ada data penjualan'))
                      else
                        ..._bestSellingProducts.map((product) => ListTile(
                              leading: CircleAvatar(
                                child: Text(product['total_sold'].toString()),
                              ),
                              title: Text(product['name']),
                              subtitle:
                                  Text('${product['total_sold']} terjual'),
                              trailing: Text(RupiahFormatter.format(
                                  product['total_revenue'])),
                            )),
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
}
