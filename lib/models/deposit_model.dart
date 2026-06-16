import 'bank_model.dart';

class DepositModel {
  final String id;
  final String userId;
  final String bankId;
  final double amount;
  final String currency;
  final String paymentMethod;
  final String? transactionId;
  final String status;
  final DateTime createdAt;
  final BankModel? bank;

  const DepositModel({
    required this.id,
    required this.userId,
    required this.bankId,
    required this.amount,
    required this.currency,
    required this.paymentMethod,
    this.transactionId,
    required this.status,
    required this.createdAt,
    this.bank,
  });

  factory DepositModel.fromJson(Map<String, dynamic> json) => DepositModel(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        bankId: json['bank_id'] as String,
        amount: (json['amount'] as num).toDouble(),
        currency: json['currency'] as String? ?? 'SLL',
        paymentMethod: json['payment_method'] as String,
        transactionId: json['transaction_id'] as String?,
        status: json['status'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        bank: json['bank'] != null
            ? BankModel.fromJson(json['bank'] as Map<String, dynamic>)
            : null,
      );

  String get paymentMethodLabel {
    switch (paymentMethod) {
      case 'orange_money':
        return 'Orange Money';
      case 'africell_money':
        return 'Africell Money';
      default:
        return 'Other Mobile Money';
    }
  }

  bool get isSuccessful => status == 'successful';
}
