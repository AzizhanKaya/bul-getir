import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'photo_service.dart';

/// Cloud Storage + Firestore satır içi yedekli fotoğraf servisi. TODO(ajan): iskelet.
class FirebasePhotoService implements PhotoService {
  FirebasePhotoService({required FirebaseStorage storage, required FirebaseFirestore firestore})
      : _storage = storage,
        _firestore = firestore;

  // ignore: unused_field
  final FirebaseStorage _storage;
  // ignore: unused_field
  final FirebaseFirestore _firestore;

  @override
  Future<String> upload({required Uint8List bytes, required String itemId}) async =>
      throw UnimplementedError();

  @override
  Future<Uint8List?> loadInline(String ref) async => null;

  @override
  Future<void> delete(String? ref) async {}
}
