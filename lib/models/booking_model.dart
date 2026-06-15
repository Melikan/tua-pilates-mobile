import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';

class BookingModel {
  final String bookingId;
  final String classId;
  final String packageId;
  final String userId;
  final String status;
  final ClassModel? classDetails;

  BookingModel({
    required this.bookingId,
    required this.classId,
    required this.packageId,
    required this.userId,
    required this.status,
    this.classDetails,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot doc,
      {ClassModel? classDetails}) {
    final data = doc.data() as Map<String, dynamic>;
    return BookingModel(
      bookingId: doc.id,
      classId: data['classId'] ?? '',
      packageId: data['packageId'] ?? '',
      userId: data['userId'] ?? '',
      status: data['status'] ?? 'unknown',
      classDetails: classDetails,
    );
  }
}
