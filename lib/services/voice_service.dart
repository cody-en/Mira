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
  bool _isProcessingAction = false; 

  // --- DRIVE & NAVIGATION PROPERTIES ---
  double _currentSpeed = 0.0;
  LatLng _currentLocation = const LatLng(21.0285, 105.8542);
  double _currentHeading = 0.0; 
  List<LatLng> _routePoints = [];
  List<Marker> _poiMarkers = []; 
  List<Marker> _alertMarkers = []; 
  bool _isSearchVisible = false; 
  bool _isNavigating = false; 

  List<dynamic> _navigationSteps = [];
  int _currentStepIndex = 0;
  String _nextInstruction = "";
  double _distanceToNextStep = 0.0;
  IconData? _trafficSign;
  DateTime _lastCameraAlert = DateTime.now();

  StreamSubscription<Position>? _positionStream;
  StreamSubscription<CompassEvent>? _compassStream;
  bool _isOverSpeed = false;

  VoiceService(this.cloudSync);

  // ✅ Getters đầy đủ cho UI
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
      if (s == 'notListening' && !_isStoppingIntentionally && _state == AssistantState.listening) {
        _process();
      }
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
        if (_isNavigating) mapController.rotate(-_currentHeading);
        notifyListeners();
      }
    });
  }

  Future<void> _initLocation() async {
    LocationPermission permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.deniedForever) return;

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 2),
    ).listen((Position position) {
      _currentLocation = LatLng(position.latitude, position.longitude);
      _currentSpeed = position.speed * 3.6;
      if (_isNavigating) {
        double targetZoom = (_distanceToNextStep > 1000) ? 14.5 : 18.0;
        mapController.move(_currentLocation, targetZoom);
      }
      _checkNearbyCameras();
      _updateNavigationProgress();
      notifyListeners();
    });
  }

  Future<void> _checkNearbyCameras() async {
    if (DateTime.now().difference(_lastCameraAlert).inSeconds < 30) return;
    final alerts = await NavigationService.getTrafficAlerts(_currentLocation);
    _alertMarkers.clear();
    for (var a in alerts) {
      final pos = LatLng(a['lat'], a['lon']);
      _alertMarkers.add(Marker(point: pos, width: 40, height: 40, child: const Icon(Icons.videocam, color: Colors.red, size: 30)));
      double dist = Geolocator.distanceBetween(_currentLocation.latitude, _currentLocation.longitude, pos.latitude, pos.longitude);
      if (dist < 500) {
        _speakPriority("Phía trước có camera phạt nguội.");
        _lastCameraAlert = DateTime.now();
        break; 
      }
    }
  }

  void _updateNavigationProgress() {
    if (_navigationSteps.isEmpty || _currentStepIndex >= _navigationSteps.length) return;
    final nextStep = _navigationSteps[_currentStepIndex];
    final Map? maneuver = nextStep['maneuver'];
    if (maneuver == null) return;
    final String instruction = maneuver['instruction']?.toString() ?? "";
    final List? location = maneuver['location'];
    if (location == null) return;

    final stepPos = LatLng(location[1].toDouble(), location[0].toDouble());
    _distanceToNextStep = Geolocator.distanceBetween(_currentLocation.latitude, _currentLocation.longitude, stepPos.latitude, stepPos.longitude);

    if (_distanceToNextStep < 30) {
      _currentStepIndex++;
      if (_currentStepIndex < _navigationSteps.length) {
        _nextInstruction = _navigationSteps[_currentStepIndex]['maneuver']['instruction'];
      }
    } else {
      _nextInstruction = instruction;
    }
  }

  // ✅ Bổ sung hàm toggleSearch bị thiếu
  void toggleSearch() {
    _isSearchVisible = !_isSearchVisible;
    notifyListeners();
  }

  Future<void> findRoute(String startAddr, String destAddr) async {
    _isSearchVisible = false;
    LatLng? start = (startAddr.isEmpty || startAddr == "Vị trí của tôi") ? _currentLocation : await NavigationService.getCoordsFromAddress(startAddr);
    LatLng? end = await NavigationService.getCoordsFromAddress(destAddr);

    if (start != null && end != null) {
      final data = await NavigationService.getFullRoute(start, end);
      if (data.isNotEmpty) {
        _routePoints = data['points'] ?? [];
        _navigationSteps = data['steps'] ?? [];
        _currentStepIndex = 0;
        mapController.move(start, 15.0);
        
        await cloudSync.syncJourney(Journey()
          ..uid = const Uuid().v4()
          ..startPoint = (startAddr.isEmpty || startAddr == "Vị trí của tôi") ? "Vị trí hiện tại" : startAddr
          ..endPoint = destAddr
          ..timestamp = DateTime.now());
      }
      notifyListeners();
    }
  }

  void startListening() {
    if (_state == AssistantState.listening) return;
    _isStoppingIntentionally = false;
    _isProcessingAction = false; 
    _state = AssistantState.listening;
    _currentText = ''; 
    notifyListeners();
    _stt.listen(onResult: (result) {
      _currentText = result.recognizedWords;
      _lastWords = result.recognizedWords;
      notifyListeners();
      if (result.finalResult) {
        _process();
      }
    }, localeId: 'vi_VN');
  }

  void stopListening() async {
    _isStoppingIntentionally = true;
    await _stt.stop();
    _state = AssistantState.idle;
    notifyListeners();
  }

  void _process() async {
    if (_isProcessingAction || _lastWords.trim().isEmpty) return;
    _isProcessingAction = true; 
    _isStoppingIntentionally = true;
    await _stt.stop();
    
    _state = AssistantState.processing;
    notifyListeners();

    await cloudSync.syncMessage(ChatMessage()
      ..uid = const Uuid().v4()
      ..role = 'user'
      ..text = _lastWords
      ..timestamp = DateTime.now());

    try {
      String reply = await QwenService.chat(_lastWords);
      String cleanReply = reply.replaceAll(RegExp(r'NAVIGATE_AB:.*|NAVIGATE:.*|PLACES:.*'), '').trim();
      
      if (reply.contains('NAVIGATE_AB:')) {
        final content = reply.split('NAVIGATE_AB:')[1].trim().replaceAll('[', '').replaceAll(']', '');
        final parts = content.split('|');
        if (parts.length >= 2) {
          await findRoute(parts[0].trim(), parts[1].trim());
          await _speak("Mira đã tìm thấy lộ trình từ ${parts[0]} đến ${parts[1]}.");
          return;
        }
      }

      if (reply.contains('NAVIGATE:')) {
        final dest = reply.split('NAVIGATE:')[1].trim().replaceAll('[', '').replaceAll(']', '');
        await findRoute("Vị trí của tôi", dest);
        await _speak("Mira đang dẫn đường tới $dest.");
        return;
      }

      await _speak(cleanReply);
    } catch (e) {
      _state = AssistantState.idle;
    } finally {
      _isProcessingAction = false;
      notifyListeners();
    }
  }

  Future<void> _speak(String text) async {
    if (text.isEmpty) return;
    await cloudSync.syncMessage(ChatMessage()
      ..uid = const Uuid().v4()
      ..role = 'assistant'
      ..text = text
      ..timestamp = DateTime.now());
    _state = AssistantState.speaking;
    _currentText = text;
    notifyListeners();
    await _tts.speak(text);
  }

  Future<void> _speakPriority(String text) async {
    await _tts.stop();
    await _tts.speak(text);
  }

  void startNavMode() { _isNavigating = true; recenter(); notifyListeners(); }
  void stopNavMode() { _isNavigating = false; _routePoints.clear(); notifyListeners(); }
  void recenter() { mapController.move(_currentLocation, 17.0); }

  @override
  void dispose() { _positionStream?.cancel(); _compassStream?.cancel(); super.dispose(); }
}
