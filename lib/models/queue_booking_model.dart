import 'bank_model.dart';
import 'service_model.dart';

class QueueBooking {
  final String id;
  final String userId;
  final String bankId;
  final String serviceId;
  final String queueNumber;
  final String status;
  final DateTime bookingDate;
  final String bookingTime;
  final int estimatedWaitMins;
  final int peopleAhead;
  final DateTime createdAt;

  // Joined fields
  final BankModel? bank;
  final ServiceModel? service;

  const QueueBooking({
    required this.id,
    required this.userId,
    required this.bankId,
    required this.serviceId,
    required this.queueNumber,
    required this.status,
    required this.bookingDate,
    required this.bookingTime,
    required this.estimatedWaitMins,
    required this.peopleAhead,
    required this.createdAt,
    this.bank,
    this.service,
  });

  factory QueueBooking.fromJson(Map<String, dynamic> json) {
    return QueueBooking(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      bankId: json['bank_id'] as String,
      serviceId: json['service_id'] as String,
      queueNumber: json['queue_number'] as String,
      status: json['status'] as String,
      bookingDate: DateTime.parse(json['booking_date'] as String),
      bookingTime: json['booking_time'] as String,
      estimatedWaitMins: json['estimated_wait_mins'] as int? ?? 25,
      peopleAhead: json['people_ahead'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      bank: json['bank'] != null
          ? BankModel.fromJson(json['bank'] as Map<String, dynamic>)
          : null,
      service: json['service'] != null
          ? ServiceModel.fromJson(json['service'] as Map<String, dynamic>)
          : null,
    );
  }

  bool get isPending   => status == 'pending';
  bool get isActive    => status == 'active';
  bool get isCalled    => status == 'called';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  QueueBooking copyWith({int? estimatedWaitMins, int? peopleAhead, String? status}) {
    return QueueBooking(
      id: id,
      userId: userId,
      bankId: bankId,
      serviceId: serviceId,
      queueNumber: queueNumber,
      status: status ?? this.status,
      bookingDate: bookingDate,
      bookingTime: bookingTime,
      estimatedWaitMins: estimatedWaitMins ?? this.estimatedWaitMins,
      peopleAhead: peopleAhead ?? this.peopleAhead,
      createdAt: createdAt,
      bank: bank,
      service: service,
    );
  }
}
