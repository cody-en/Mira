import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

class WakeWordService {
  final SpeechToText stt; // Dùng chung instance
  bool _isListening = false;
  final Function() onWake;
  final Function(String) onTextUpdate;
  final List<String> wakePhrases;

  WakeWordService({
    required this.stt,
    required this.onWake,
    required this.onTextUpdate,
    this.wakePhrases = const ["hey mira", "mira ơi", "mira à", "mira nghe"]
  });

  // Không cần init riêng vì đã dùng chung instance đã init từ VoiceService

  Future<void> start() async {
    _isListening = true;
    if (stt.isListening) return;

    debugPrint("🎧 WakeWord starting to listen...");
    await stt.listen(
      onResult: (result) {
        onTextUpdate(result.recognizedWords);

        if (result.finalResult) {
          final text = result.recognizedWords.toLowerCase();
          final matched = wakePhrases.any((phrase) => text.contains(phrase));
          if (matched) {
            debugPrint('🔔 Wake word detected: "$text"');
            onWake();
          }
        }
      },
      localeId: 'vi_VN',
      listenFor: const Duration(hours: 23),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
    );
  }

  void stop() {
    _isListening = false;
    // Không gọi stt.stop() ở đây để tránh ngắt quãng VoiceService vô lý
  }
}
