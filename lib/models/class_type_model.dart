import 'package:cloud_firestore/cloud_firestore.dart';

class ClassTypeModel {
  final String id;
  final String name;
  final int defaultCapacity;

  ClassTypeModel({
    required this.id,
    required this.name,
    required this.defaultCapacity,
  });

  factory ClassTypeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClassTypeModel(
      id: doc.id,
      name: data['name'] ?? '',
      defaultCapacity: (data['defaultCapacity'] as num? ?? 8).toInt(),
    );
  }
}
