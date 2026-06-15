import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:timezone/timezone.dart' as tz;

class ClassService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionPath = 'classes';

  Stream<List<ClassModel>> getClassesStream(
      {String? branch,
      DateTime? date,
      String? instructorId,
      bool fetchPastClasses = false}) {
    Query query = _firestore.collection(_collectionPath);

    if (branch != null && branch != 'Tümü') {
      query = query.where('branch', isEqualTo: branch);
    }

    if (instructorId != null) {
      query = query.where('instructorId', isEqualTo: instructorId);
    }

    if (date != null) {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));
      query = query
          .where('classDateTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('classDateTime', isLessThan: Timestamp.fromDate(endOfDay));
    } else if (!fetchPastClasses) {
      final location = tz.getLocation('Europe/Istanbul');
      final nowInTurkey = tz.TZDateTime.now(location);
      query = query.where('classDateTime',
          isGreaterThan: Timestamp.fromDate(nowInTurkey));
    }

    // HATA DÜZELTİLDİ: descending: true yerine descending: false yapıldı.
    // Bu sayede en yakın tarihli ders en üstte görünür.
    return query.orderBy('classDateTime', descending: false).snapshots().map(
        (snapshot) =>
            snapshot.docs.map((doc) => ClassModel.fromFirestore(doc)).toList());
  }

  Future<List<UserModel>> getAttendees(List<String> attendeeIds) async {
    if (attendeeIds.isEmpty) return [];
    // Firestore 'in' sorgusu 30 elemanla sınırlıdır, gerekirse kodun bu kısmı güncellenmeli.
    final snapshot = await _firestore
        .collection('users')
        .where(FieldPath.documentId, whereIn: attendeeIds)
        .get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  Future<void> updateClass(String classId, Map<String, dynamic> data) async {
    await _firestore.collection(_collectionPath).doc(classId).update(data);
  }

  Future<void> createClass(Map<String, dynamic> classData) async {
    await _firestore.collection('classes').add(classData);
  }

  Future<void> createClassesInBatch(List<Map<String, dynamic>> classes) async {
    final batch = _firestore.batch();
    for (var classData in classes) {
      final docRef = _firestore.collection('classes').doc();
      batch.set(docRef, classData);
    }
    await batch.commit();
  }

  Future<String> deleteClassAndRefund(ClassModel classToDelete) async {
    final classDocRef =
        _firestore.collection(_collectionPath).doc(classToDelete.id);
    final attendeeIds = classToDelete.attendees;

    final location = tz.getLocation('Europe/Istanbul');
    final nowInTurkey = tz.TZDateTime.now(location);
    final isPastClass = classToDelete.classDateTime.isBefore(nowInTurkey);

    if (isPastClass || attendeeIds.isEmpty) {
      await classDocRef.delete();
      return 'Ders silindi.${isPastClass ? ' Geçmiş ders olduğu için hak iadesi yapılmadı.' : ''}';
    }

    await _firestore.runTransaction((transaction) async {
      for (final userId in attendeeIds) {
        final userDocRef = _firestore.collection('users').doc(userId);
        final userDoc = await transaction.get(userDocRef);
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          final packages =
              List<Map<String, dynamic>>.from(userData['packages'] ?? []);
          final activePackages = packages
              .where((p) =>
                  (p['expiryDate'] as Timestamp).toDate().isAfter(nowInTurkey))
              .toList();
          activePackages.sort((a, b) => (b['expiryDate'] as Timestamp)
              .compareTo(a['expiryDate'] as Timestamp));
          if (activePackages.isNotEmpty) {
            final packageToRefund = activePackages.first;
            final packageIndex =
                packages.indexWhere((p) => p['id'] == packageToRefund['id']);
            if (packageIndex != -1) {
              packages[packageIndex]['classesRemaining'] += 1;
              transaction.update(userDocRef, {'packages': packages});
            }
          }
        }
      }
      transaction.delete(classDocRef);
    });
    return 'Ders silindi ve katılımcıların hakları iade edildi.';
  }
}
