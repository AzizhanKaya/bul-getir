import 'package:cloud_firestore/cloud_firestore.dart';

import '../local/item_dao.dart';
import '../local/local_photo_store.dart';
import '../remote/photo_service.dart';
import 'sync_service.dart';

/// Firestore ile gerçek eşitleme. TODO(ajan): henüz iskelet.
class FirestoreSyncService extends LocalOnlySyncService {
  FirestoreSyncService({
    required FirebaseFirestore firestore,
    required ItemDao dao,
    required PhotoService photos,
    required LocalPhotoStore localPhotos,
  })  : _firestore = firestore,
        _dao = dao,
        _photos = photos,
        _localPhotos = localPhotos;

  // ignore: unused_field
  final FirebaseFirestore _firestore;
  // ignore: unused_field
  final ItemDao _dao;
  // ignore: unused_field
  final PhotoService _photos;
  // ignore: unused_field
  final LocalPhotoStore _localPhotos;
}
