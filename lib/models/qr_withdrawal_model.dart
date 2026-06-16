class QrWithdrawalModel {
  final String id;
  final String userId;
  final String? bookingId;
  final String referenceId;
  final String qrData;
  final String status;
  final DateTime? expiresAt;
  final DateTime createdAt;

  const QrWithdrawalModel({
    required this.id,
    required this.userId,
    this.bookingId,
    required this.referenceId,
    required this.qrData,
    required this.status,
    this.expiresAt,
    required this.createdAt,
  });

  factory QrWithdrawalModel.fromJson(Map<String, dynamic> json) => QrWithdrawalModel(
        id: json['id'] as String,
        userId: json['user_id'] as String,
        bookingId: json['booking_id'] as String?,
        referenceId: json['reference_id'] as String,
        qrData: json['qr_data'] as String,
        status: json['status'] as String,
        expiresAt: json['expires_at'] != null
            ? DateTime.parse(json['expires_at'] as String)
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  bool get isActive  => status == 'active';
  bool get isExpired => status == 'expired';
}
