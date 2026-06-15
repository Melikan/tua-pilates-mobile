import 'package:cloud_firestore/cloud_firestore.dart';

class ClassModel {
  final String id;
  final String title;
  final String instructorId;
  final String instructorName;
  final DateTime classDateTime;
  final int duration;
  final int capacity;
  final List<String> attendees;
  final String branch;
  final String? classStatus;

  ClassModel({
    required this.id,
    required this.title,
    required this.instructorId,
    required this.instructorName,
    required this.classDateTime,
    required this.duration,
    required this.capacity,
    required this.attendees,
    required this.branch,
    this.classStatus,
  });

  factory ClassModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ClassModel(
      id: doc.id,
      title: data['title'] ?? '',
      instructorId: data['instructorId'] ?? '',
      instructorName: data['instructorName'] ?? '',
      classDateTime: (data['classDateTime'] as Timestamp).toDate(),
      duration: (data['duration'] as num? ?? 0).toInt(),
      capacity: (data['capacity'] as num? ?? 0).toInt(),
      attendees: List<String>.from(data['attendees'] ?? []),
      branch: data['branch'] ?? '',
      classStatus: data['classStatus'],
    );
  }
}
