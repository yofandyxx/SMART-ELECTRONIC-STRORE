class Transaction {
  int? id;
  DateTime date;
  int total;
  int payment;
  int change;

  Transaction({
    this.id,
    required this.date,
    required this.total,
    required this.payment,
    required this.change,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'total': total,
      'payment': payment,
      'change': change,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'],
      date: DateTime.parse(map['date']),
      total: map['total'],
      payment: map['payment'],
      change: map['change'],
    );
  }
}