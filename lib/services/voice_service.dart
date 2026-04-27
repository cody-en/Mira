import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart'; 
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_compass/flutter_compass.dart';
import '../models/chat_message.dart';
import '../models/journey.dart';
import 'qwen_service.dart';
import 'cloud_sync.dart';
import 'navigation_service.dart';
import 'package:uuid/uuid.dart';

enum AssistantState { idle, listening, processing, speaking }

class VoiceService extends ChangeNotifier {
  final CloudSync cloudSync;
  final SpeechToText _stt = SpeechToText(); 
  final FlutterTts _tts = FlutterTts();
  final MapController mapController = MapController();
  
  AssistantState _state = AssistantState.idle;
  String _lastWords = '';
  String _currentText = ''; 
  bool _isStoppingIntentionally = false; 
  bool _isTtsInitialized = false;

  // --- DRIVE & NAVIGATION PROPERTIES ---
  double _currentSpeed = 0.0;
  LatLng _currentLocation = const LatLng(21.0285, 105.8542);
  double _currentHeading = 0.0; 
  List<LatLng> _routePoints = [];
  List<Marker> _poiMarkers = []; 
  List<Marker> _alertMarkers = []; 
  bool _isSearchVisible = false; 
  bool _isNavigating = false; 

  // STEP-BY-STEP NAV & ALERTS
  List<dynamic> _navigationSteps = [];
  int _currentStepIndex = 0;
  String _nextInstruction = "";
  double _distanceToNextStep = 0.0;
  IconData? _trafficSign;
  String _lastAlertedInstruction = ""; // FIX: Thêm biến bị thiếu
  DateTime _lastCameraAlert = DateTime.now();

  StreamSubscription<Position>? _positionStream;
  StreamSubscription<CompassEvent>? _compassStream;
  bool _isOverSpeed = false;

  VoiceService(this.cloudSync);

  // Getters
  AssistantState get state => _state;
  bool get isListening => _state == AssistantState.listening;
  String get currentText => _currentText; 
  double get currentSpeed => _currentSpeed;
  LatLng get currentLocation => _currentLocation;
  double get currentHeading => _currentHeading;
  List<LatLng> get routePoints => _routePoints;
  List<Marker> get poiMarkers => _poiMarkers;
  List<Marker> get alertMarkers => _alertMarkers;
  bool get isSearchVisible => _isSearchVisible;
  String get nextInstruction => _nextInstruction;
  double get distanceToNextStep => _distanceToNextStep;
  bool get isOverSpeed => _isOverSpeed;
  IconData? get trafficSign => _trafficSign;
  bool get isNavigating => _isNavigating;
  List<dynamic> get navigationSteps => _navigationSteps;

  Future<void> init() async {
    await _initSTT();
    await _initTTS();
    await _initLocation();
    await _initCompass();
  }

  Future<void> _initSTT() async {
    await _stt.initialize(onStatus: (s) {
      if (s == 'notListening' && !_isStoppingIntentionally && _state == AssistantState.listening) _process();
    });
  }

  Future<void> _initTTS() async {
    if (_isTtsInitialized) return;
    await _tts.setLanguage('vi-VN');
    if (Platform.isAndroid) await _tts.setEngine('com.google.android.tts');
    _tts.setCompletionHandler(() {
      _state = AssistantState.idle;
      notifyListeners();
    });
    _isTtsInitialized = true;
  }

  Future<void> _initCompass() async {
    _compassStream = FlutterCompass.events?.listen((event) {
      double? heading = event.heading;
      if (heading != null) {
        _currentHeading = heading;
        if (_isNavigating) {
          mapController.rotate(-_currentHeading);
        }
        notifyListeners();
      }
    });
  }

  Future<void> _initLocation() async {
    LocationPermission permission = await Geolocator.requestPermission();
    try {
      await Geolocator.requestPermission();
      // ... lấy vị trí
      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 2),
      ).listen((Position position) {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _currentSpeed = position.speed * 3.6;

        if (_isNavigating) {
          double targetZoom = (_distanceToNextStep > 1000) ? 14.5 : 18.0;
          mapController.move(_currentLocation, targetZoom);
        }

        if (_currentSpeed > 80 && !_isOverSpeed) {
          _isOverSpeed = true;
          _speakPriority("Dạ, bạn đang chạy nhanh quá rồi. Chú ý nhé.");
        } else if (_currentSpeed <= 80) { _isOverSpeed = false; }

        _checkNearbyCameras();
        _updateNavigationProgress();
        notifyListeners();
      });
    } catch (e) {
      debugPrint("❌ User từ chối GPS: $e");
      // Fallback về vị trí mặc định hoặc thông báo UI
    }
    if (permission == LocationPermission.deniedForever) return;
  }

  Future<void> _checkNearbyCameras() async {
    if (DateTime.now().difference(_lastCameraAlert).inSeconds < 30) return;

    final alerts = await NavigationService.getTrafficAlerts(_currentLocation);
    _alertMarkers.clear();
    
    for (var a in alerts) {
      final pos = LatLng(a['lat'], a['lon']);
      _alertMarkers.add(Marker(
        point: pos,
        width: 40, height: 40,
        child: const Icon(Icons.videocam, color: Colors.red, size: 30),
      ));

      double dist = Geolocator.distanceBetween(_currentLocation.latitude, _currentLocation.longitude, pos.latitude, pos.longitude);
      if (dist < 500) {
        _speakPriority("Phía trước có camera phạt nguội. Bạn đi cẩn thận nhé.");
        _lastCameraAlert = DateTime.now();
        break; 
      }
    }
  }

  void _updateNavigationProgress() {
    if (_navigationSteps.isEmpty || _currentStepIndex >= _navigationSteps.length) {
      _trafficSign = null;
      return;
    }

    final nextStep = _navigationSteps[_currentStepIndex];
    final Map? maneuver = nextStep['maneuver'];
    if (maneuver == null) return;

    final String instruction = maneuver['instruction']?.toString() ?? "";
    final List? location = maneuver['location'];
    if (location == null || location.length < 2) return;

    final stepPos = LatLng(location[1].toDouble(), location[0].toDouble());
    
    _distanceToNextStep = Geolocator.distanceBetween(
      _currentLocation.latitude, _currentLocation.longitude,
      stepPos.latitude, stepPos.longitude
    );

    String instrLower = instruction.toLowerCase();
    if (instrLower.contains('rẽ trái')) _trafficSign = Icons.turn_left;
    else if (instrLower.contains('rẽ phải')) _trafficSign = Icons.turn_right;
    else if (instrLower.contains('đi thẳng')) _trafficSign = Icons.straight;
    else if (instrLower.contains('vòng xuyến')) _trafficSign = Icons.autorenew;
    else _trafficSign = Icons.navigation;

    // Logic cảnh báo giọng nói theo khoảng cách (Google/Vietmap style)
    if (_lastAlertedInstruction != instruction) {
      if (_distanceToNextStep <= 500 && _distanceToNextStep > 450) {
        _speakPriority("Trong 500 mét nữa, $instruction");
        _lastAlertedInstruction = instruction;
      } else if (_distanceToNextStep <= 150 && _distanceToNextStep > 100) {
        _speakPriority("Chuẩn bị: $instruction");
        _lastAlertedInstruction = instruction;
      }
    }

    if (_distanceToNextStep < 30) {
      _currentStepIndex++;
      if (_currentStepIndex < _navigationSteps.length) {
        final nextM = _navigationSteps[_currentStepIndex]['maneuver'];
        final nextI = nextM?['instruction']?.toString() ?? "";
        _nextInstruction = nextI;
        if (nextI.isNotEmpty) _speakPriority(nextI); 
      } else {
        _nextInstruction = "Bạn đã đến nơi rồi.";
        _speakPriority(_nextInstruction);
        _navigationSteps.clear();
        _trafficSign = null;
      }
    } else {
      _nextInstruction = instruction;
    }
  }

  void toggleSearch() { _isSearchVisible = !_isSearchVisible; notifyListeners(); }
  void recenter() { mapController.move(_currentLocation, 17.0); mapController.rotate(-_currentHeading); }

  Future<void> findRoute(String startAddr, String destAddr) async {
    _isSearchVisible = false;
    LatLng? start = (startAddr.isEmpty || startAddr == "Vị trí của tôi") 
        ? _currentLocation : await NavigationService.getCoordsFromAddress(startAddr);
    LatLng? end = await NavigationService.getCoordsFromAddress(destAddr);

    if (start != null && end != null) {
      final data = await NavigationService.getFullRoute(start, end);
      if (data.isNotEmpty) {
        _routePoints = data['points'] ?? [];
        _navigationSteps = data['steps'] ?? [];
        _currentStepIndex = 0;
        _poiMarkers.clear();
        mapController.move(start, 15.0);
        await _saveJourney(startAddr.isEmpty ? "Vị trí hiện tại" : startAddr, destAddr);
      }
      notifyListeners();
    }
  }

  Future<void> _saveJourney(String start, String end) async {
    final journey = Journey()
      ..uid = const Uuid().v4()
      ..startPoint = start
      ..endPoint = end
      ..timestamp = DateTime.now();
    await cloudSync.isar.writeTxn(() => cloudSync.isar.journeys.put(journey));
    cloudSync.notifyListeners();
  }

  void startListening() {
    _isStoppingIntentionally = false;
    _state = AssistantState.listening;
    _currentText = ''; 
    notifyListeners();
    _stt.listen(onResult: (result) {
      _currentText = result.recognizedWords;
      _lastWords = result.recognizedWords;
      notifyListeners();
      if (result.finalResult) _process();
    }, localeId: 'vi_VN');
  }

  void stopListening() async {
    _isStoppingIntentionally = true;
    await _stt.stop();
    _state = AssistantState.idle;
    notifyListeners();
  }

  void _process() async {
    if (_state != AssistantState.listening) return;
    _isStoppingIntentionally = true;
    await _stt.stop();
    if (_lastWords.isEmpty) { _state = AssistantState.idle; notifyListeners(); return; }

    _state = AssistantState.processing;
    notifyListeners();

    await cloudSync.saveLocalMessage(ChatMessage()..uid = const Uuid().v4()..role = 'user'..text = _lastWords..timestamp = DateTime.now());

    try {
      String reply = await QwenService.chat(_lastWords);
      String cleanReply = reply.replaceAll(RegExp(r'NAVIGATE_AB:.*|NAVIGATE:.*|PLACES:.*'), '').trim();
      
      if (reply.contains('NAVIGATE_AB:')) {
        final content = reply.split('NAVIGATE_AB:')[1].trim().replaceAll('[', '').replaceAll(']', '');
        final parts = content.split('|');
        if (parts.length >= 2) {
          await findRoute(parts[0].trim(), parts[1].trim());
          await _speak("Mira đang chuẩn bị lộ trình cho bạn.");
          return;
        }
      }

      if (reply.contains('NAVIGATE:')) {
        final dest = reply.split('NAVIGATE:')[1].trim().replaceAll('[', '').replaceAll(']', '');
        await findRoute("Vị trí của tôi", dest);
        await _speak("Mira đang tìm đường tới $dest.");
        return;
      }

      if (reply.contains('PLACES:')) {
        final parts = reply.split('PLACES:')[1].trim().replaceAll('[', '').replaceAll(']', '').split('|');
        List<String> names = await _handlePlacesDiscovery(parts);
        if (names.isNotEmpty) {
          await _speak(cleanReply + "\nMira đã ghim ${names.join(", ")} lên bản đồ.");
          return;
        }
      }
      
      await _speak(cleanReply);
    } catch (e) { _state = AssistantState.idle; notifyListeners(); }
  }

  Future<List<String>> _handlePlacesDiscovery(List<String> places) async {
    _poiMarkers.clear();
    _routePoints.clear();
    _navigationSteps.clear();
    List<String> foundNames = [];

    for (var name in places) {
      if (name.trim().isEmpty) continue;
      final coords = await NavigationService.getCoordsFromAddress(name);
      if (coords != null) {
        foundNames.add(name.trim());
        _poiMarkers.add(Marker(
          point: coords,
          width: 120, height: 90,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)]),
                child: Text(name.trim(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
              ),
              const Icon(Icons.location_on, color: Colors.orange, size: 30),
            ],
          ),
        ));
      }
    }
    if (_poiMarkers.isNotEmpty) mapController.move(_poiMarkers.first.point, 14.0);
    notifyListeners();
    return foundNames;
  }

  Future<void> _speak(String text) async {
    String cleanText = text.replaceAll(RegExp(r'[*#_~]'), '').trim();
    if (cleanText.isEmpty) return;

    await cloudSync.saveLocalMessage(ChatMessage()..uid = const Uuid().v4()..role = 'assistant'..text = cleanText..timestamp = DateTime.now());
    _state = AssistantState.speaking;
    _currentText = cleanText;
    notifyListeners();
    await _tts.speak(cleanText);
  }

  Future<void> _speakPriority(String text) async {
    await _tts.stop();
    _currentText = text;
    notifyListeners();
    await _tts.speak(text);
  }

  void startNavMode() { _isNavigating = true; _currentStepIndex = 0; recenter(); notifyListeners(); }
  void stopNavMode() { _isNavigating = false; mapController.rotate(0); _routePoints.clear(); _navigationSteps.clear(); _nextInstruction = ""; notifyListeners(); }

  @override
  void dispose() { _positionStream?.cancel(); _compassStream?.cancel(); _tts.stop(); _stt.stop(); super.dispose(); }
}
