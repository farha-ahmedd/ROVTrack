class Transaction {
  final int id;
  final double amount;
  final String type;
  final String category;
  final String? description;
  final String date;
  final int? linkedTripId;
  final String? createdAt;
  final String? updatedAt;

  Transaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.category,
    this.description,
    required this.date,
    this.linkedTripId,
    this.createdAt,
    this.updatedAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] ?? 0,
      amount: (json['amount'] ?? 0).toDouble(),
      type: json['type'] ?? '',
      category: json['category'] ?? '',
      description: json['description'],
      date: json['date'] ?? '',
      linkedTripId: json['linked_trip_id'],
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }
}
