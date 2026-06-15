// lib/models/attendee_model.dart

class Attendee {
  final String userId;
  final String fullName;
  final String? phoneNumber;
  final String bookingId;
  final String? packageId;

  Attendee({
    required this.userId,
    required this.fullName,
    this.phoneNumber,
    required this.bookingId,
    this.packageId,
  });
}
