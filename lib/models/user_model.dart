import 'package:cloud_firestore/cloud_firestore.dart';

class PigeonUserDetails {
  final String? id;
  final String name;
  final int classesAssigned;
  final int classesRemaining;
  final Timestamp assignedAt;
  final Timestamp expiryDate;
  final num price;
  final int durationWeeks;

  PigeonUserDetails({
    this.id,
    required this.name,
    required this.classesAssigned,
    required this.classesRemaining,
    required this.assignedAt,
    required this.expiryDate,
    required this.price,
    required this.durationWeeks,
  });

  factory PigeonUserDetails.fromMap(Map<String, dynamic> map) {
    return PigeonUserDetails(
      id: map['id'],
      name: map['name'] ?? '',
      classesAssigned: map['classesAssigned'] ?? 0,
      classesRemaining: map['classesRemaining'] ?? map['sessions'] ?? 0,
      assignedAt: map['assignedAt'] ?? Timestamp.now(),
      expiryDate: map['expiryDate'] ?? Timestamp.now(),
      price: map['price'] ?? 0,
      durationWeeks: map['durationWeeks'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'classesAssigned': classesAssigned,
      'classesRemaining': classesRemaining,
      'assignedAt': assignedAt,
      'expiryDate': expiryDate,
      'price': price,
      'durationWeeks': durationWeeks,
    };
  }
}

class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String role;
  final bool isAdmin;
  final List<PigeonUserDetails> packages;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.role = 'member',
    this.isAdmin = false,
    this.packages = const [],
  });

  // BU METOD TAMAMEN GÜVENLİ HALE GETİRİLDİ
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    // YENİ EKLENEN DEBUG SATIRLARI
    print('--- UserModel.fromFirestore çağrıldı ---');
    print('Döküman ID: ${doc.id}');
    print('Gelen "packages" verisi: ${data['packages']}');
    print('Verinin Tipi: ${data['packages'].runtimeType}');
    // ------------------------------------

    // packages alanını güvenli bir şekilde işle
    List<PigeonUserDetails> packagesList = [];
    final dynamic packagesData = data['packages'];
    if (packagesData is List) {
      packagesList = packagesData
          .where((p) => p is Map<String, dynamic>) // Sadece Map olanları al
          .map((p) => PigeonUserDetails.fromMap(p as Map<String, dynamic>))
          .toList();
    }

    return UserModel(
      id: doc.id,
      fullName: data['fullName'] ?? '',
      email: data['email'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      role: data['role'] ?? 'member',
      isAdmin: data['isAdmin'] ?? false,
      packages: packagesList,
    );
  }

  // Bu metod eksikti, eklendi.
  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'role': role,
      'isAdmin': isAdmin,
      'packages': packages.map((p) => p.toMap()).toList(),
    };
  }
}
