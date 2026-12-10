import 'dart:io';
import 'dart:ui' as ui;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/ocr_models.dart';

abstract class OcrService {
  Future<OcrScanResult> recognize(String imagePath);
  Future<void> dispose();
}

class MlKitOcrService implements OcrService {
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  @override
  Future<OcrScanResult> recognize(String imagePath) async {
    final recognized = await _recognizer.processImage(
      InputImage.fromFilePath(imagePath),
    );
    final size = await _imageSize(imagePath);

    final blocks = recognized.blocks
        .map(
          (b) => OcrBlock(
            text: b.text,
            left: b.boundingBox.left,
            top: b.boundingBox.top,
            width: b.boundingBox.width,
            height: b.boundingBox.height,
            lineCount: b.lines.length,
          ),
        )
        .toList();

    return OcrScanResult(
      imagePath: imagePath,
      rawText: recognized.text,
      blocks: blocks,
      imageWidth: size.width,
      imageHeight: size.height,
    );
  }

  Future<ui.Size> _imageSize(String path) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      await File(path).readAsBytes(),
    );
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final size = ui.Size(
      descriptor.width.toDouble(),
      descriptor.height.toDouble(),
    );
    descriptor.dispose();
    buffer.dispose();
    return size;
  }

  @override
  Future<void> dispose() => _recognizer.close();
}
