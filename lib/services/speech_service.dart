import 'dart:async';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;
  bool _isListening = false;

  bool get isListening => _isListening;
  bool get isAvailable => _isInitialized;

  final _resultController = StreamController<String>.broadcast();
  final _statusController = StreamController<bool>.broadcast();

  Stream<String> get onResult => _resultController.stream;
  Stream<bool> get onStatusChange => _statusController.stream;

  Future<bool> initialize() async {
    if (_isInitialized) return true;

    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) return false;

    _isInitialized = await _speech.initialize(
      onError: (error) {
        _isListening = false;
        _statusController.add(false);
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
          _statusController.add(false);
        }
      },
    );

    return _isInitialized;
  }

  Future<void> startListening() async {
    if (!_isInitialized || _isListening) return;

    _isListening = true;
    _statusController.add(true);

    await _speech.listen(
      onResult: (result) {
        if (result.finalResult) {
          _resultController.add(result.recognizedWords);
          _isListening = false;
          _statusController.add(false);
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      localeId: 'en_US',
    );
  }

  Future<void> stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    _isListening = false;
    _statusController.add(false);
  }

  void dispose() {
    _resultController.close();
    _statusController.close();
  }
}
