import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _recognizer;

  /// Serializes calls: ML Kit's recognizer is not safe to drive from two
  /// `processImage` futures at once, and the scan pass plus the retry queue
  /// can overlap. Each request waits for the previous one to finish.
  Future<void> _tail = Future<void>.value();
  bool _closed = false;

  OcrService() : _recognizer = TextRecognizer();

  Future<String> extractText(String imagePath) => _enqueue(() async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognisedText = await _recognizer.processImage(inputImage);
    return recognisedText.text;
  });

  Future<String> extractTextFromFile(File imageFile) => _enqueue(() async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognisedText = await _recognizer.processImage(inputImage);
    return recognisedText.text;
  });

  Future<String> _enqueue(Future<String> Function() run) {
    if (_closed) {
      return Future.error(StateError('OcrService has been disposed'));
    }
    final task = _tail.then((_) => run());
    // Keep the queue alive after a failed image: a single unreadable
    // screenshot must not poison every later OCR call.
    _tail = task.then<void>((_) {}, onError: (Object _) {});
    return task.catchError((Object error) {
      throw error is Exception ? error : Exception('OCR failed: $error');
    });
  }

  void dispose() {
    _closed = true;
    _recognizer.close();
  }
}
