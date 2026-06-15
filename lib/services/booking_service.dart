import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tua_pilates_mobil/models/booking_model.dart';
import 'package:tua_pilates_mobil/models/class_model.dart';
import 'package:timezone/timezone.dart' as tz;

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<BookingModel>> getDetailedBookings(String userId) async {
    final bookingsSnapshot = await _firestore
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .get();

    if (bookingsSnapshot.docs.isEmpty) return [];

    final classIds = bookingsSnapshot.docs
        .map((doc) => doc.data()['classId'] as String)
        .toSet()
        .toList();
    if (classIds.isEmpty) return [];

    final classesSnapshot = await _firestore
        .collection('classes')
        .where(FieldPath.documentId, whereIn: classIds)
        .get();

    final Map<String, ClassModel> classDetailsMap = {
      for (var doc in classesSnapshot.docs)
        doc.id: ClassModel.fromFirestore(doc)
    };

    return bookingsSnapshot.docs
        .map((doc) => BookingModel.fromFirestore(doc,
            classDetails: classDetailsMap[doc.data()['classId']]))
        .where((b) => b.classDetails != null)
        .toList();
  }

  Future<void> bookClass(String classId, String userId) async {
    final location = tz.getLocation('Europe/Istanbul');
    final nowInTurkey = tz.TZDateTime.now(location);

    await _firestore.runTransaction((transaction) async {
      final classDocRef = _firestore.collection('classes').doc(classId);
      final userDocRef = _firestore.collection('users').doc(userId);

      final classDoc = await transaction.get(classDocRef);
      final userDoc = await transaction.get(userDocRef);

      if (!classDoc.exists || !userDoc.exists) {
        throw Exception("Ders veya kullanıcı verisi bulunamadı.");
      }

      final classData = classDoc.data()!;
      final userData = userDoc.data()!;

      final attendees = List<String>.from(classData['attendees'] ?? []);
      if (attendees.contains(userId))
        throw Exception("Bu derse zaten kayıtlısınız.");
      if (attendees.length >= classData['capacity'])
        throw Exception("Bu dersin kontenjanı dolu.");

      final packages =
          List<Map<String, dynamic>>.from(userData['packages'] ?? []);
      final activePackages = packages
          .where((p) =>
              (p['expiryDate'] as Timestamp).toDate().isAfter(nowInTurkey) &&
              p['classesRemaining'] > 0)
          .toList();

      if (activePackages.isEmpty)
        throw Exception("Geçerli ve yeterli ders hakkınız yok.");

      activePackages.sort((a, b) => (a['expiryDate'] as Timestamp)
          .compareTo(b['expiryDate'] as Timestamp));

      final packageToUse = activePackages.first;
      final packageIndex =
          packages.indexWhere((p) => p['id'] == packageToUse['id']);
      packages[packageIndex]['classesRemaining'] -= 1;

      transaction.update(userDocRef, {'packages': packages});
      transaction.update(classDocRef, {
        'attendees': FieldValue.arrayUnion([userId])
      });

      final newBookingRef = _firestore.collection('bookings').doc();
      transaction.set(newBookingRef, {
        'userId': userId,
        'classId': classId,
        'packageId': packageToUse['id'],
        'bookingDate': FieldValue.serverTimestamp(),
        'status': 'active',
      });
    });
  }

  Future<void> cancelBooking(BookingModel booking) async {
    final location = tz.getLocation('Europe/Istanbul');
    final nowInTurkey = tz.TZDateTime.now(location);

    if (booking.classDetails!.classDateTime.difference(nowInTurkey).inHours <
        6) {
      throw Exception("Derse 6 saatten az kaldığı için iptal edilemez.");
    }

    await _firestore.runTransaction((transaction) async {
      final classDocRef = _firestore.collection('classes').doc(booking.classId);
      final userDocRef = _firestore.collection('users').doc(booking.userId);
      final bookingDocRef =
          _firestore.collection('bookings').doc(booking.bookingId);

      final userDoc = await transaction.get(userDocRef);
      if (!userDoc.exists) throw Exception("Kullanıcı bulunamadı.");

      final userData = userDoc.data()!;
      final packages =
          List<Map<String, dynamic>>.from(userData['packages'] ?? []);
      final packageIndex =
          packages.indexWhere((p) => p['id'] == booking.packageId);

      if (packageIndex != -1) {
        packages[packageIndex]['classesRemaining'] += 1;
        transaction.update(userDocRef, {'packages': packages});
      } else {
        print("İptal edilen derse ait paket bulunamadı: ${booking.packageId}");
      }

      transaction.update(classDocRef, {
        'attendees': FieldValue.arrayRemove([booking.userId])
      });
      transaction.update(bookingDocRef, {'status': 'cancelled'});
    });
  }
}
