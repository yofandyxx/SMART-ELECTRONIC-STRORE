import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/product.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../models/transaction_detail.dart';
import '../widgets/cart_item_widget.dart';
import '../widgets/rupiah_formatter.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Product> _allProducts = [];
  List<Product> _products = [];
  List<Category> _categories = [];
  int? _selectedCategoryId;
  String _searchQuery = '';

  final Map<int, int> _cart = {};
  int _discount = 0;
  final _paymentController = TextEditingController();

  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _paymentController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _loadCategories();
    await _loadProducts();
  }

  Future<void> _loadCategories() async {
    final categories = await _dbHelper.getCategories();
    if (!mounted) return;
    setState(() {
      _categories = categories;
    });
  }

  Future<void> _loadProducts() async {
    final products = await _dbHelper.getProducts();
    if (!mounted) return;
    setState(() {
      _allProducts = products;
      _products = products.where((p) {
        final matchesCategory =
            _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
        final matchesSearch =
            p.name.toLowerCase().contains(_searchQuery.toLowerCase());
        return matchesCategory && matchesSearch && p.stock > 0;
      }).toList();
    });
  }

  Product? _findProductById(int productId) {
    for (final product in _allProducts) {
      if (product.id == productId) return product;
    }
    return null;
  }

  int get _subtotal {
    int total = 0;
    _cart.forEach((productId, qty) {
      final product = _findProductById(productId);
      if (product != null) {
        total += product.price * qty;
      }
    });
    return total;
  }

  int get _tax {
    return (_subtotal * 0.11).round();
  }

  int get _total {
    return _subtotal + _tax - _discount;
  }

  int get _change {
    if (_paymentController.text.isEmpty) return 0;
    final payment = int.tryParse(_paymentController.text) ?? 0;
    return payment - _total;
  }

  void _addToCart(Product product) {
    final productId = product.id;
    if (productId == null) return;

    setState(() {
      final currentQty = _cart[productId] ?? 0;
      if (currentQty < product.stock) {
        _cart[productId] = currentQty + 1;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stok ${product.name} tidak mencukupi')),
        );
      }
    });
  }

  void _updateQuantity(int productId, int newQty) {
    setState(() {
      if (newQty <= 0) {
        _cart.remove(productId);
      } else {
        final product = _findProductById(productId);
        if (product == null) return;
        if (newQty <= product.stock) {
          _cart[productId] = newQty;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Stok ${product.name} hanya ${product.stock}')),
          );
        }
      }
    });
  }

  void _removeFromCart(int productId) {
    setState(() {
      _cart.remove(productId);
    });
  }

  Future<void> _processPayment() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keranjang belanja kosong')),
      );
      return;
    }

    final payment = int.tryParse(_paymentController.text) ?? 0;
    if (payment < _total) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uang bayar kurang')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final transaction = Transaction(
        date: DateTime.now(),
        total: _total,
        payment: payment,
        change: _change,
      );

      List<TransactionDetail> details = [];
      for (var entry in _cart.entries) {
        final product = _findProductById(entry.key);
        if (product == null) continue;
        details.add(TransactionDetail(
          productId: entry.key,
          qty: entry.value,
          price: product.price,
          subtotal: product.price * entry.value,
          transactionId: 0, // Will be set in insertTransaction
        ));
      }

      await _dbHelper.insertTransaction(transaction, details);

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Pembayaran Berhasil'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total: ${RupiahFormatter.format(_total)}'),
                Text('Bayar: ${RupiahFormatter.format(payment)}'),
                Text('Kembalian: ${RupiahFormatter.format(_change)}'),
                const Divider(),
                const Text('Terima kasih telah berbelanja!'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {
                    _cart.clear();
                    _discount = 0;
                    _paymentController.clear();
                  });
                  _loadProducts();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir (POS)'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Product list header
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey[100],
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari produk...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                    _loadProducts();
                  },
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('Semua'),
                        selected: _selectedCategoryId == null,
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategoryId = null;
                          });
                          _loadProducts();
                        },
                      ),
                      const SizedBox(width: 8),
                      ..._categories.map((category) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(category.name),
                              selected: _selectedCategoryId == category.id,
                              onSelected: (selected) {
                                setState(() {
                                  _selectedCategoryId =
                                      selected ? category.id : null;
                                });
                                _loadProducts();
                              },
                            ),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Product grid
          Expanded(
            flex: 2,
            child: _products.isEmpty
                ? const Center(child: Text('Tidak ada produk'))
                : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.5,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: _products.length,
                    itemBuilder: (context, index) {
                      final product = _products[index];
                      final qtyInCart = _cart[product.id] ?? 0;
                      return Card(
                        elevation: 4,
                        child: InkWell(
                          onTap: () => _addToCart(product),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: Icon(
                                      Icons.inventory,
                                      size: 48,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                ),
                                Text(
                                  product.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  RupiahFormatter.format(product.price),
                                  style: const TextStyle(color: Colors.green),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Stok: ${product.stock}'),
                                    if (qtyInCart > 0)
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.green,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          qtyInCart.toString(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Cart section
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade300,
                  offset: const Offset(0, -2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Column(
              children: [
                // Cart items
                if (_cart.isNotEmpty)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _cart.length,
                      itemBuilder: (context, index) {
                        final entry = _cart.entries.elementAt(index);
                        final product = _findProductById(entry.key);
                        if (product == null) {
                          return const SizedBox.shrink();
                        }
                        return CartItemWidget(
                          product: product,
                          quantity: entry.value,
                          onIncrease: () =>
                              _updateQuantity(entry.key, entry.value + 1),
                          onDecrease: () =>
                              _updateQuantity(entry.key, entry.value - 1),
                          onRemove: () => _removeFromCart(entry.key),
                        );
                      },
                    ),
                  ),

                // Summary
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal:'),
                          Text(RupiahFormatter.format(_subtotal)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('PPN 11%:'),
                          Text(RupiahFormatter.format(_tax)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Diskon:'),
                          Row(
                            children: [
                              SizedBox(
                                width: 100,
                                child: TextField(
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: '0',
                                    suffixText: 'Rp',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _discount = int.tryParse(value) ?? 0;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total:',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            RupiahFormatter.format(_total),
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Uang Bayar:'),
                          SizedBox(
                            width: 150,
                            child: TextField(
                              controller: _paymentController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: '0',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                              ),
                              onChanged: (value) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      if (_change > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Kembalian:',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                RupiahFormatter.format(_change),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _isProcessing ? null : _processPayment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child: _isProcessing
                            ? const CircularProgressIndicator()
                            : const Text('BAYAR',
                                style: TextStyle(fontSize: 18)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
