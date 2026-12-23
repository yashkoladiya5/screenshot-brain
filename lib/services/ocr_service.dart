import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _recognizer;

  /// Serializes calls: ML Kit's recognizer is not safe to drive from two
  /// `processImage` futures at once, and the scan pass plus the retry queue
  /// can overlap. Each request waits for the previous one to finish.
  Future<void> _tail = Future<void>.value();
  bool _closed = false;

  OcrService() : _recognizer = TextRecognizer();

  Future<String> extractText(String imagePath) {
    final path = imagePath.trim();
    if (path.isEmpty) {
      return Future.error(ArgumentError.value(imagePath, 'imagePath'));
    }
    return _enqueue(() async {
      // The trimmed path is what gets handed to the plugin: the guard above
      // accepted `path\n` (trailing newline from a paste), but the native
      // layer failed on the untrimmed original.
      final inputImage = InputImage.fromFilePath(path);
      final recognisedText = await _recognizer.processImage(inputImage);
      return recognisedText.text;
    });
  }

  Future<String> extractTextFromFile(File imageFile) {
    if (imageFile.path.trim().isEmpty) {
      return Future.error(ArgumentError.value(imageFile, 'imageFile'));
    }
    return _enqueue(() async {
      final inputImage = InputImage.fromFile(imageFile);
      final recognisedText = await _recognizer.processImage(inputImage);
      return recognisedText.text;
    });
  }

  Future<String> _enqueue(Future<String> Function() run) {
    if (_closed) {
      return Future.error(StateError('OcrService has been disposed'));
    }
    final task = _tail.then((_) => run());
    // Keep the queue alive after a failed image: a single unreadable
    // screenshot must not poison every later OCR call.
    _tail = task.then<void>((_) {}, onError: (Object _) {});
    return task.catchError((Object error, StackTrace stack) {
      // Preserve the original stack: the previous wrapping threw a fresh
      // exception from the catch callback, so every OCR failure in the logs
      // pointed at this line instead of the failing image/plugin call.
      if (error is Exception) {
        Error.throwWithStackTrace(error, stack);
      }
      Error.throwWithStackTrace(Exception('OCR failed: $error'), stack);
    });
  }

  /// Stops accepting work and closes the native recognizer once the in-flight
  /// request (if any) finishes.
  ///
  /// Closing immediately used to tear down the recognizer while a queued
  /// `processImage` was still running, which surfaces as a native crash when
  /// a scan outlives the screen that started it. Idempotent.
  void dispose() {
    if (_closed) return;
    _closed = true;
    // `whenComplete` forwards a failure from close() into an unhandled async
    // error; closing a native recognizer is best-effort during teardown.
    _tail.whenComplete(_recognizer.close).catchError((
      Object error,
      StackTrace stack,
    ) {
      debugPrint('[OcrService] close failed: $error\n$stack');
    });
  }
}
