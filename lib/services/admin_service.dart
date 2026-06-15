// lib/services/admin_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';
import 'package:tua_pilates_mobil/models/branch_model.dart';
import 'package:tua_pilates_mobil/models/class_type_model.dart';
import 'package:tua_pilates_mobil/models/attendee_model.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

class AdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // =======================================================================
  // USER MANAGEMENT (Üye Yönetimi)
  // =======================================================================

  Stream<List<UserModel>> getUsersStream() {
    return _firestore.collection('users').orderBy('fullName').snapshots().map(
        (snapshot) =>
            snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList());
  }

  // YENİDEN EKLENDİ: Tüm kullanıcıları bir kere çeker
  Future<List<UserModel>> getAllUsers() async {
    final snapshot =
        await _firestore.collection('users').orderBy('fullName').get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(userId).update(data);
  }

  Future<void> deleteUser(String userId) async {
    await _firestore.collection('users').doc(userId).delete();
  }

  Future<void> assignPackage(
      String userId, Map<String, dynamic> packageData) async {
    await _firestore.collection('users').doc(userId).update({
      'packages': FieldValue.arrayUnion([packageData])
    });
  }

  // =======================================================================
  // ATTENDEE MANAGEMENT (Katılımcı Yönetimi)
  // =======================================================================

  Future<List<Attendee>> getAttendeesWithDetails(String classId) async {
    final bookingsQuery = await _firestore
        .collection('bookings')
        .where('classId', isEqualTo: classId)
        .where('status', isEqualTo: 'active')
        .get();

    if (bookingsQuery.docs.isEmpty) return [];

    final bookingsData = bookingsQuery.docs
        .map((doc) => {'bookingId': doc.id, ...doc.data()})
        .toList();
    final userIds = bookingsData.map((b) => b['userId'] as String).toList();

    if (userIds.isEmpty) return [];

    final usersQuery = await _firestore
        .collection('users')
        .where(FieldPath.documentId, whereIn: userIds)
        .get();
    final usersData = {for (var doc in usersQuery.docs) doc.id: doc.data()};

    return bookingsData.map((booking) {
      final user = usersData[booking['userId']];
      return Attendee(
        userId: booking['userId'],
        fullName: user?['fullName'] ?? 'İsimsiz Üye',
        phoneNumber: user?['phoneNumber'],
        bookingId: booking['bookingId'],
        packageId: booking['packageId'],
      );
    }).toList();
  }

  Future<void> cancelBookingAndRefund({
    required String userId,
    required String classId,
    required String bookingId,
    String? packageId,
  }) async {
    final location = tz.getLocation('Europe/Istanbul');

    await _firestore.runTransaction((transaction) async {
      final userDocRef = _firestore.collection('users').doc(userId);
      final classDocRef = _firestore.collection('classes').doc(classId);
      final bookingDocRef = _firestore.collection('bookings').doc(bookingId);

      final userDoc = await transaction.get(userDocRef);
      if (!userDoc.exists) throw Exception("Üye bulunamadı.");

      final userData = userDoc.data()!;
      List<dynamic> packages = List.from(userData['packages'] ?? []);
      int packageIndex = -1;
      if (packageId != null) {
        packageIndex = packages.indexWhere((p) => p['id'] == packageId);
      }

      if (packageIndex != -1) {
        packages[packageIndex]['classesRemaining'] =
            (packages[packageIndex]['classesRemaining'] ?? 0) + 1;
      } else {
        packages.sort((a, b) => (b['expiryDate'] as Timestamp)
            .compareTo(a['expiryDate'] as Timestamp));
        final nowInTurkey = tz.TZDateTime.now(location);
        int activePackageIndex = packages.indexWhere((p) =>
            (p['expiryDate'] as Timestamp).toDate().isAfter(nowInTurkey));

        if (activePackageIndex != -1) {
          packages[activePackageIndex]['classesRemaining'] =
              (packages[activePackageIndex]['classesRemaining'] ?? 0) + 1;
        } else {
          throw Exception(
              "Üyenin hak iadesi yapılacak aktif bir paketi bulunamadı.");
        }
      }

      transaction.update(userDocRef, {'packages': packages});
      transaction.update(classDocRef, {
        'attendees': FieldValue.arrayRemove([userId])
      });
      transaction.update(bookingDocRef, {'status': 'cancelled_by_admin'});
    });
  }

  // YENİDEN EKLENDİ: Bir üyeyi derse ekler
  Future<void> addAttendeeToClass({
    required String userId,
    required String classId,
    required String packageId,
  }) async {
    const uuid = Uuid();
    await _firestore.runTransaction((transaction) async {
      final userDocRef = _firestore.collection('users').doc(userId);
      final classDocRef = _firestore.collection('classes').doc(classId);

      final userDoc = await transaction.get(userDocRef);
      final classDoc = await transaction.get(classDocRef);

      if (!userDoc.exists) throw Exception("Üye bulunamadı.");
      if (!classDoc.exists) throw Exception("Ders bulunamadı.");

      final userData = userDoc.data()!;
      final classData = classDoc.data()!;

      if ((classData['attendees'] as List).length >=
          (classData['capacity'] as int)) {
        throw Exception("Bu dersin kontenjanı dolu.");
      }
      if ((classData['attendees'] as List).contains(userId)) {
        throw Exception("Bu üye zaten derse kayıtlı.");
      }

      List<dynamic> packages = List.from(userData['packages'] ?? []);
      final packageIndex = packages.indexWhere((p) => p['id'] == packageId);

      if (packageIndex == -1)
        throw Exception("Seçilen paket üyede bulunamadı.");
      if ((packages[packageIndex]['classesRemaining'] ?? 0) <= 0) {
        throw Exception("Seçilen pakette yeterli ders hakkı yok.");
      }

      packages[packageIndex]['classesRemaining'] -= 1;
      transaction.update(userDocRef, {'packages': packages});

      transaction.update(classDocRef, {
        'attendees': FieldValue.arrayUnion([userId])
      });

      final newBookingRef = _firestore.collection('bookings').doc(uuid.v4());
      transaction.set(newBookingRef, {
        'userId': userId,
        'classId': classId,
        'packageId': packageId,
        'bookingDate': Timestamp.now(),
        'status': 'active'
      });
    });
  }

  // =======================================================================
  // GENERAL MANAGEMENT (Genel Yönetim)
  // =======================================================================

  Stream<List<BranchModel>> getBranchesStream() {
    return _firestore.collection('branches').orderBy('name').snapshots().map(
        (snapshot) => snapshot.docs
            .map((doc) => BranchModel.fromFirestore(doc))
            .toList());
  }

  Future<void> addBranch(String name) async {
    if (name.trim().isEmpty) throw Exception('Şube adı boş olamaz.');
    await _firestore.collection('branches').add({'name': name.trim()});
  }

  Future<void> deleteBranch(String branchId) async {
    await _firestore.collection('branches').doc(branchId).delete();
  }

  Future<List<ClassTypeModel>> getClassTypes() async {
    final snapshot =
        await _firestore.collection('classTypes').orderBy('name').get();
    return snapshot.docs
        .map((doc) => ClassTypeModel.fromFirestore(doc))
        .toList();
  }

  Future<List<UserModel>> getInstructors() async {
    final snapshot = await _firestore
        .collection('users')
        .where('role', whereIn: ['instructor', 'admin']).get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  // =======================================================================
  // REPORTING (Raporlama)
  // =======================================================================

  Future<Map<String, dynamic>> generateInstructorReport({
    required String instructorId,
    required int month,
    required int year,
  }) async {
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final classesQuery = await _firestore
        .collection('classes')
        .where('instructorId', isEqualTo: instructorId)
        .where('classDateTime', isGreaterThanOrEqualTo: startDate)
        .where('classDateTime', isLessThanOrEqualTo: endDate)
        .get();

    final monthlyClasses = classesQuery.docs;
    if (monthlyClasses.isEmpty) {
      return {
        'totalClasses': 0,
        'totalAttendees': 0,
        'instructorNoShowCount': 0,
        'totalRevenue': 0.0
      };
    }

    int totalAttendees = 0;
    int instructorNoShowCount = 0;
    double totalRevenue = 0.0;

    final allAttendeeIds = monthlyClasses
        .expand((doc) => List<String>.from(doc.data()['attendees'] ?? []))
        .toSet()
        .toList();
    final Map<String, List<dynamic>> userPackagesMap = {};

    if (allAttendeeIds.isNotEmpty) {
      final usersSnapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: allAttendeeIds)
          .get();
      for (var doc in usersSnapshot.docs) {
        userPackagesMap[doc.id] = doc.data()['packages'] ?? [];
      }
    }

    for (var classDoc in monthlyClasses) {
      final classData = classDoc.data();
      totalAttendees += (classData['attendees'] as List<dynamic>? ?? []).length;
      if (classData['classStatus'] == 'instructor_no_show') {
        instructorNoShowCount++;
      }

      for (var attendeeId in (classData['attendees'] as List<dynamic>? ?? [])) {
        final packages = userPackagesMap[attendeeId] ?? [];
        final activePackage = packages.firstWhere(
          (p) =>
              (p['price'] as num? ?? 0) > 0 &&
              (p['classesAssigned'] as num? ?? 0) > 0,
          orElse: () => null,
        );
        if (activePackage != null) {
          final price = (activePackage['price'] as num).toDouble();
          final assigned = (activePackage['classesAssigned'] as num).toDouble();
          totalRevenue += (price / assigned);
        }
      }
    }

    return {
      'totalClasses': monthlyClasses.length,
      'totalAttendees': totalAttendees,
      'instructorNoShowCount': instructorNoShowCount,
      'totalRevenue': totalRevenue,
    };
  }
}
