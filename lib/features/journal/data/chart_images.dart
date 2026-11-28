import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Picks a chart or broker screenshot, keeps a copy with the journal and
/// reads its text. Tests override [chartImagesProvider].
abstract interface class ChartImages {
  /// Lets the trader choose an image; returns the kept copy's path, or null.
  Future<String?> pick();

  /// Text on the image, or null where this device can't read images
  /// (Windows for now: the trader pastes the platform's text instead).
  /// TODO(backend): a vision model behind Supabase for every platform and for chart levels.
  Future<String?> read(String path);

  /// Removes a kept copy (a chart taken off a trade).
  Future<void> delete(String path);
}

final chartImagesProvider = Provider<ChartImages>((ref) => DeviceChartImages());

class DeviceChartImages implements ChartImages {
  @override
  Future<String?> pick() async {
    final picked = await FilePicker.pickFiles(type: FileType.image);
    final source = picked.firstOrNull?.path;
    if (source == null) return null;
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/doji_charts');
    await dir.create(recursive: true);
    final dot = source.lastIndexOf('.');
    final ext = dot < 0 ? '.png' : source.substring(dot);
    final kept = await File(source).copy('${dir.path}/${const Uuid().v4()}$ext');
    return kept.path;
  }

  @override
  Future<String?> read(String path) async {
    if (!(Platform.isAndroid || Platform.isIOS)) return null;
    final recognizer = TextRecognizer();
    try {
      return (await recognizer.processImage(InputImage.fromFilePath(path))).text;
    } finally {
      await recognizer.close();
    }
  }

  @override
  Future<void> delete(String path) async {
    final f = File(path);
    if (f.existsSync()) await f.delete();
  }
}
