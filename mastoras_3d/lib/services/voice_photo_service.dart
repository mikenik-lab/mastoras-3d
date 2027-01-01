import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

class PickedPhoto {
  final String name;
  final Uint8List bytes;

  const PickedPhoto({required this.name, required this.bytes});
}

class VoicePhotoService {
  final ImagePicker _picker = ImagePicker();
  final SpeechToText _speech = SpeechToText();
  bool _speechReady = false;

  Future<PickedPhoto?> pickPhoto({bool fromCamera = false}) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      return PickedPhoto(name: file.name, bytes: bytes);
    } catch (_) {
      return null;
    }
  }

  Future<bool> startListening({
    required void Function(String words) onResult,
    required void Function(String message) onUnavailable,
  }) async {
    try {
      if (!_speechReady) {
        _speechReady = await _speech.initialize(
          onError: (_) {},
          onStatus: (_) {},
        );
      }
      if (!_speechReady) {
        onUnavailable('Η φωνητική αναγνώριση δεν είναι διαθέσιμη σε αυτή τη συσκευή.');
        return false;
      }

      await _speech.listen(
        listenOptions: SpeechListenOptions(localeId: 'el_GR'),
        onResult: (res) => onResult(res.recognizedWords),
      );
      return true;
    } catch (_) {
      onUnavailable('Η φωνητική αναγνώριση δεν μπόρεσε να ξεκινήσει.');
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      if (_speech.isListening) {
        await _speech.stop();
      }
    } catch (_) {}
  }
}
