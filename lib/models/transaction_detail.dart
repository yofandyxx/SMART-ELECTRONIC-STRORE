class TransactionDetail {
  int? id;
  int transactionId;
  int productId;
  int qty;
  int price;
  int subtotal;

  TransactionDetail({
    this.id,
    required this.transactionId,
    required this.productId,
    required this.qty,
    required this.price,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'product_id': productId,
      'qty': qty,
      'price': price,
      'subtotal': subtotal,
    };
  }

  factory TransactionDetail.fromMap(Map<String, dynamic> map) {
    return TransactionDetail(
      id: map['id'],
      transactionId: map['transaction_id'],
      productId: map['product_id'],
      qty: map['qty'],
      price: map['price'],
      subtotal: map['subtotal'],
    );
  }
}