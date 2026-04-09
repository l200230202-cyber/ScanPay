class Expense {
  final int? id;
  final double amount;
  final String date;
  final String? store;
  final String? items;

  Expense({this.id, required this.amount, required this.date, this.store, this.items});

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'amount': amount,
      'date': date,
      'store': store ?? "Toko",
      'items': items ?? "",
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      date: map['date'] as String,
      store: map['store'] as String?,
      items: map['items'] as String?,
    );
  }
}