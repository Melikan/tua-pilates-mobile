import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tua_pilates_mobil/models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collectionPath = 'users';

  // --- BU SİZİN MEVCUT FONKSİYONUNUZ ---
  // Uygulamanın başka yerlerinde tek seferlik veri çekmek için kullanılabilir,
  // bu yüzden bu fonksiyonu silmiyoruz, olduğu gibi bırakıyoruz.
  Future<UserModel> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection(_collectionPath).doc(uid).get();
      if (!doc.exists) {
        throw Exception('Kullanıcı veritabanında bulunamadı.');
      }
      return UserModel.fromFirestore(doc);
    } catch (e) {
      // Konsolda hatayı görmek için bu satır faydalı olabilir.
      print('UserService Hata - getUserData: $e');
      throw Exception('Kullanıcı verisi alınamadı.');
    }
  }

  // --- YENİ EKLENEN STREAM FONKSİYONU ---
  // AuthWrapper'daki "yarış durumu" (race condition) sorununu çözmek için
  // bu fonksiyonu ekliyoruz. Bu fonksiyon, kullanıcı verisini anlık olarak dinler.
  // Veri Firestore'a yazıldığı anda, StreamBuilder'a haber verir.
  Stream<UserModel> getUserStream(String uid) {
    final docRef = _firestore.collection(_collectionPath).doc(uid);

    return docRef.snapshots().map((snapshot) {
      // .snapshots() bir Stream<DocumentSnapshot> döndürür.
      // .map() ile bu stream'i Stream<UserModel>'a dönüştürüyoruz.

      if (!snapshot.exists) {
        // Eğer kayıt sonrası gecikme yaşanıyorsa veya belge silinmişse,
        // stream bir hata fırlatır. StreamBuilder'ın snapshot.hasError
        // bölümü bu hatayı yakalayacaktır.
        throw Exception('Kullanıcı verisi henüz mevcut değil veya silinmiş.');
      }
      // Gelen veriyi UserModel'a çevirip stream'e gönderiyoruz.
      return UserModel.fromFirestore(snapshot);
    });
  }
}
