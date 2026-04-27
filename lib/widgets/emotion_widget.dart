import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math';
import '../services/voice_service.dart';

class EmotionWidget extends StatefulWidget {
  const EmotionWidget({super.key});

  @override
  State<EmotionWidget> createState() => _EmotionWidgetState();
}

class _EmotionWidgetState extends State<EmotionWidget> {
  String _currentFace = "(◕‿◕)";
  AssistantState? _lastState;

  static const List<String> _idleEmotions = ["(◕‿◕)", "(• ◡ •)", "(^◡^ )", "(〃‿〃)"];
  static const List<String> _speakingEmotions = ["(๑˃ᴗ˂๑)", "(^▽^ )", "(≧◡≦)", "(o^▽^o)"];
  static const String _listeningEmotion = "(•̀ᴗ•́)و ̑̑";
  static const String _processingEmotion = "( ˙꒳​˙ )";

  void _updateFace(AssistantState state) {
    if (_lastState == state) return; // Chỉ đổi icon khi trạng thái thực sự khác đi

    setState(() {
      _lastState = state;
      switch (state) {
        case AssistantState.listening:
          _currentFace = _listeningEmotion;
          break;
        case AssistantState.processing:
          _currentFace = _processingEmotion;
          break;
        case AssistantState.speaking:
          _currentFace = _speakingEmotions[Random().nextInt(_speakingEmotions.length)];
          break;
        default:
          _currentFace = _idleEmotions[Random().nextInt(_idleEmotions.length)];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vs = context.watch<VoiceService>();
    _updateFace(vs.state);

    Color color;
    switch (vs.state) {
      case AssistantState.listening: color = Colors.deepPurple; break;
      case AssistantState.processing: color = Colors.orange; break;
      case AssistantState.speaking: color = Colors.pinkAccent; break;
      default: color = Colors.grey;
    }

    return SizedBox(
      width: 150,
      height: 150,
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.8, end: 1.0).animate(animation),
                child: child,
              ),
            );
          },
          child: Container(
            key: ValueKey<String>(_currentFace + vs.state.toString()),
            width: 120,
            height: 120,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.3), width: 2),
            ),
            child: Text(
              _currentFace,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: color,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
