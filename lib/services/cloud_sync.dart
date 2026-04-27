import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_message.dart';
import '../models/journey.dart';
import './auth_service.dart';

class CloudSync extends ChangeNotifier {
  final Isar isar;
  final AuthService _authService;
  final _db = FirebaseFirestore.instance;
  late final String _deviceId; // Unique ID cho thiết bị hiện tại
  String? _currentUserId;
  
  StreamSubscription? _chatSubscription;
  StreamSubscription? _journeySubscription;

  CloudSync(this.isar, this._authService) {
    _deviceId = const Uuid().v4(); // Khởi tạo deviceId duy nhất khi app chạy
    _currentUserId = _authService.currentUserId;
    _listenAuthChanges();
    if (_currentUserId != null) _listenCloud();
  }

  void _listenAuthChanges() {
    _authService.addListener(_onAuthStateChanged);
  }

  void _onAuthStateChanged() {
    final newUserId = _authService.currentUserId;
    if (newUserId != _currentUserId) {
      _currentUserId = newUserId;
      _listenCloud();
      notifyListeners();
    }
  }

  void _cancelCloudListeners() {
    _chatSubscription?.cancel();
    _chatSubscription = null;
    _journeySubscription?.cancel();
    _journeySubscription = null;
  }

  @override
  void dispose() {
    _authService.removeListener(_onAuthStateChanged);
    _cancelCloudListeners();
    super.dispose();
  }

  // ✅ CHỈ lưu và đẩy lên Cloud từ thiết bị GỐC
  Future<void> syncMessage(ChatMessage msg) async {
    if (_currentUserId == null) return;
    
    msg.uid = msg.uid.isEmpty ? const Uuid().v4() : msg.uid;
    msg.deviceId = _deviceId;
    msg.accountId = _currentUserId;

    // 1. Lưu Isar local trước
    await isar.writeTxn(() => isar.chatMessages.put(msg));
    
    // 2. Đẩy Firestore
    try {
      await _db.collection('users').doc(_currentUserId).collection('chats').doc(msg.uid).set({
        'uid': msg.uid,
        'role': msg.role,
        'text': msg.text,
        'timestamp': msg.timestamp.toIso8601String(),
        'deviceId': _deviceId, // Quan trọng: lưu ID thiết bị gửi
        'accountId': _currentUserId,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("❌ Firestore Error: $e");
    }
    notifyListeners();
  }

  // ✅ CHỈ lưu và đẩy lên Cloud cho Journey
  Future<void> syncJourney(Journey journey) async {
    if (_currentUserId == null) return;
    journey.uid = journey.uid.isEmpty ? const Uuid().v4() : journey.uid;
    journey.accountId = _currentUserId;

    await isar.writeTxn(() => isar.journeys.put(journey));
    
    try {
      await _db.collection('users').doc(_currentUserId).collection('journeys').doc(journey.uid).set({
        'uid': journey.uid,
        'startPoint': journey.startPoint,
        'endPoint': journey.endPoint,
        'timestamp': journey.timestamp.toIso8601String(),
        'deviceId': _deviceId,
        'accountId': _currentUserId,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("❌ Firestore Journey Error: $e");
    }
    notifyListeners();
  }

  // ✅ ĐỒNG BỘ: Chỉ lấy dữ liệu TỪ THIẾT BỊ KHÁC
  void _listenCloud() {
    _cancelCloudListeners();
    if (_currentUserId == null) return;

    // Lắng nghe Chat
    _chatSubscription = _db
        .collection('users')
        .doc(_currentUserId)
        .collection('chats')
        .where('deviceId', isNotEqualTo: _deviceId) // CHỐNG DUPLICATE: Bỏ qua tin nhắn của chính mình
        .snapshots()
        .listen((snapshot) async {
      await isar.writeTxn(() async {
        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.removed) continue;
          final data = change.doc.data();
          if (data == null) continue;

          final uid = data['uid'] as String?;
          if (uid == null) continue;

          final existing = await isar.chatMessages.filter().uidEqualTo(uid).findFirst();
          if (existing == null) {
            final msg = ChatMessage()
              ..uid = uid
              ..role = data['role'] ?? 'user'
              ..text = data['text'] ?? ''
              ..timestamp = DateTime.tryParse(data['timestamp'] ?? '') ?? DateTime.now()
              ..deviceId = data['deviceId']
              ..accountId = _currentUserId;
            await isar.chatMessages.put(msg);
          }
        }
      });
      notifyListeners();
    });

    // Lắng nghe Journey
    _journeySubscription = _db
        .collection('users')
        .doc(_currentUserId)
        .collection('journeys')
        .where('deviceId', isNotEqualTo: _deviceId) // CHỐNG DUPLICATE
        .snapshots()
        .listen((snapshot) async {
      await isar.writeTxn(() async {
        for (var change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.removed) continue;
          final data = change.doc.data();
          if (data == null) continue;

          final uid = data['uid'] as String?;
          if (uid == null) continue;

          final existing = await isar.journeys.filter().uidEqualTo(uid).findFirst();
          if (existing == null) {
            final journey = Journey()
              ..uid = uid
              ..startPoint = data['startPoint'] ?? ''
              ..endPoint = data['endPoint'] ?? ''
              ..timestamp = DateTime.tryParse(data['timestamp'] ?? '') ?? DateTime.now()
              ..accountId = _currentUserId;
            await isar.journeys.put(journey);
          }
        }
      });
      notifyListeners();
    });
  }

  Future<List<ChatMessage>> getHistory() async {
    if (_currentUserId == null) return [];
    return await isar.chatMessages
        .filter()
        .accountIdEqualTo(_currentUserId!)
        .sortByTimestampDesc()
        .findAll();
  }

  Future<List<Journey>> getJourneyHistory() async {
    if (_currentUserId == null) return [];
    return await isar.journeys
        .filter()
        .accountIdEqualTo(_currentUserId!)
        .sortByTimestampDesc()
        .findAll();
  }
}
