import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_message.dart';
import '../models/journey.dart';
import './auth_service.dart'; // New import

class CloudSync extends ChangeNotifier {
  final Isar isar;
  final AuthService _authService; // New: AuthService instance
  final _db = FirebaseFirestore.instance;
  String? _deviceId;
  String? _currentUserId; // New: Store current user ID
  
  StreamSubscription? _chatSubscription; // To manage chat stream
  StreamSubscription? _journeySubscription; // To manage journey stream

  CloudSync(this.isar, this._authService) {
    _deviceId = const Uuid().v4();
    _currentUserId = _authService.currentUserId;
    _listenAuthChanges();
    _listenCloud(); // Initial listen based on current user
  }

  void _listenAuthChanges() {
    _authService.isLoggedInn.addListener(() {
      if (_authService.isLoggedInn.value) {
        _currentUserId = _authService.currentUserId;
        _listenCloud(); // Re-listen when logged in
      } else {
        _currentUserId = null;
        _cancelCloudListeners(); // Cancel listeners when logged out
        notifyListeners(); // To clear data from UI
      }
    });

    _authService.addListener(_onAuthStateChanged);
  }

  void _onAuthStateChanged() {
    if (_authService.isLoggedIn) {
      _currentUserId = _authService.currentUserId;
      _listenCloud(); // Re-listen when logged in
    } else {
      _currentUserId = null;
      _cancelCloudListeners(); // Cancel listeners when logged out
      notifyListeners(); // Clear UI
    }
  }

  void _cancelCloudListeners() {
    _chatSubscription?.cancel();
    _chatSubscription = null;
    _journeySubscription?.cancel();
    _journeySubscription = null;
  }

  // ✅ QUAN TRỌNG: Override dispose để tránh memory leak & crash khi hot-restart
  @override
  void dispose() {
    _authService.removeListener(_onAuthStateChanged);
    _cancelCloudListeners();
    super.dispose();
  }

  Future<void> saveLocalMessage(ChatMessage msg) async {
    if (_currentUserId == null) return; // Only save if logged in

    msg.deviceId = _deviceId;
    msg.accountId = _currentUserId; // Set accountId
    await isar.writeTxn(() => isar.chatMessages.put(msg));
    notifyListeners();
    _pushMessageToCloud(msg);
  }

  Future<void> _pushMessageToCloud(ChatMessage msg) async {
    if (_currentUserId == null) return; // Only push if logged in
    try {
      await _db.collection('users').doc(_currentUserId).collection('chats').doc(msg.uid).set({
        'uid': msg.uid,
        'role': msg.role,
        'text': msg.text,
        'timestamp': msg.timestamp.toIso8601String(),
        'deviceId': msg.deviceId,
        'accountId': msg.accountId, // Include accountId
      });
    } catch (e) {
      debugPrint("☁️ Cloud Push Message Error: $e");
    }
  }

  Future<void> saveLocalJourney(Journey journey) async {
    if (_currentUserId == null) return; // Only save if logged in

    journey.accountId = _currentUserId; // Set accountId
    await isar.writeTxn(() => isar.journeys.put(journey));
    notifyListeners();
    _pushJourneyToCloud(journey);
  }

  Future<void> _pushJourneyToCloud(Journey journey) async {
    if (_currentUserId == null) return; // Only push if logged in
    try {
      await _db.collection('users').doc(_currentUserId).collection('journeys').doc(journey.uid).set({
        'uid': journey.uid,
        'startPoint': journey.startPoint,
        'endPoint': journey.endPoint,
        'timestamp': journey.timestamp.toIso8601String(),
        'accountId': journey.accountId, // Include accountId
      });
    } catch (e) {
      debugPrint("☁️ Cloud Push Journey Error: $e");
    }
  }

  void _listenCloud() { // This method will now listen to both chats and journeys for the current user
    _cancelCloudListeners(); // Cancel previous listeners before setting new ones

    if (_currentUserId == null) return; // Don't listen if not logged in

    // Listen to chat messages
    _chatSubscription = _db.collection('users').doc(_currentUserId).collection('chats')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      isar.writeTxn(() async {
        for (var doc in snapshot.docChanges) {
          final data = doc.doc.data() ?? <String, dynamic>{};
          if (data.isEmpty) continue;

          final uid = data['uid'] as String?;
          if (uid == null) continue;

          final existing = await isar.chatMessages
              .filter()
              .uidEqualTo(uid)
              .accountIdEqualTo(_currentUserId!) // Filter by accountId
              .findFirst();

          if (existing == null) {
            final msg = ChatMessage()
              ..uid = uid
              ..role = data['role'] as String? ?? 'user'
              ..text = data['text'] as String? ?? ''
              ..timestamp = data['timestamp'] != null
                  ? DateTime.parse(data['timestamp'] as String)
                  : DateTime.now()
              ..deviceId = data['deviceId'] as String?
              ..accountId = data['accountId'] as String?; // Set accountId

            await isar.chatMessages.put(msg);
          }
        }
        notifyListeners();
      });
    });

    // Listen to journeys
    _journeySubscription = _db.collection('users').doc(_currentUserId).collection('journeys')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      isar.writeTxn(() async {
        for (var doc in snapshot.docChanges) {
          final data = doc.doc.data() ?? <String, dynamic>{};
          if (data.isEmpty) continue;

          final uid = data['uid'] as String?;
          if (uid == null) continue;

          final existing = await isar.journeys
              .filter()
              .uidEqualTo(uid)
              .accountIdEqualTo(_currentUserId!) // Filter by accountId
              .findFirst();

          if (existing == null) {
            final journey = Journey()
              ..uid = uid
              ..startPoint = data['startPoint'] as String? ?? ''
              ..endPoint = data['endPoint'] as String? ?? ''
              ..timestamp = data['timestamp'] != null
                  ? DateTime.parse(data['timestamp'] as String)
                  : DateTime.now()
              ..accountId = data['accountId'] as String?; // Set accountId

            await isar.journeys.put(journey);
          }
        }
        notifyListeners();
      });
    });
  }

  Future<List<ChatMessage>> getHistory() {
    if (_currentUserId == null) return Future.value([]); // Return empty if not logged in
    return isar.chatMessages.filter().accountIdEqualTo(_currentUserId!).sortByTimestampDesc().findAll();
  }
  
  Future<List<Journey>> getJourneyHistory() {
    if (_currentUserId == null) return Future.value([]); // Return empty if not logged in
    return isar.journeys.filter().accountIdEqualTo(_currentUserId!).sortByTimestampDesc().findAll();
  }
}
