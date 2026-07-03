import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/listing.dart';

class ListingService {
  ListingService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _listings =>
      _firestore.collection('listings');

  Stream<List<AlojaListing>> watchListings() {
    // OJO: antes se usaba .orderBy('updatedAt', descending: true) directo
    // en Firestore. Firestore EXCLUYE de los resultados cualquier
    // documento cuyo campo 'updatedAt' este ausente o "pendiente" (recien
    // escrito con FieldValue.serverTimestamp() y aun no confirmado por el
    // servidor). Eso hacia que, justo al sembrar publicaciones o crear una
    // nueva, otras (o todas) desaparecieran momentaneamente o quedaran
    // ocultas. Ahora se traen todos los documentos sin orderBy y se
    // ordenan del lado del cliente.
    return _listings.snapshots().map((snapshot) {
      final docs = snapshot.docs.toList()
        ..sort((a, b) {
          final aRaw = a.data()['updatedAt'];
          final bRaw = b.data()['updatedAt'];
          final aDate = aRaw is Timestamp
              ? aRaw.toDate()
              : DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = bRaw is Timestamp
              ? bRaw.toDate()
              : DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });
      return docs
          .map((doc) => AlojaListing.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  Future<void> saveListing(AlojaListing listing) {
    return _listings.doc(listing.id).set({
      ...listing.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteListing(String id) {
    return _listings.doc(id).delete();
  }

  Future<void> seedIfEmpty(List<AlojaListing> seedListings) async {
    final snapshot = await _listings.limit(1).get();
    if (snapshot.docs.isNotEmpty) return;
    final batch = _firestore.batch();
    for (final listing in seedListings) {
      batch.set(_listings.doc(listing.id), {
        ...listing.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  // A diferencia de seedIfEmpty, esto SIEMPRE asegura que estas publicaciones
  // de ejemplo existan (usa merge, no pisa cambios que ya se le hayan hecho
  // a esos IDs), sin importar si la coleccion ya tiene otras publicaciones
  // reales creadas por operadores.
  Future<void> ensureSeedListings(List<AlojaListing> seedListings) async {
    final batch = _firestore.batch();
    for (final listing in seedListings) {
      batch.set(_listings.doc(listing.id), {
        ...listing.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }
}
