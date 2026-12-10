import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

class ScanOutput {
  const ScanOutput({required this.imagePaths});

  final List<String> imagePaths;
}

abstract class ScannerService {
  /// Mengembalikan null bila pengguna membatalkan pemindaian.
  Future<ScanOutput?> scan();
}

class MlKitScannerService implements ScannerService {
  @override
  Future<ScanOutput?> scan() async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: const {DocumentFormat.jpeg},
        mode: ScannerMode.full,
        pageLimit: 1,
        isGalleryImport: true,
      ),
    );

    try {
      final result = await scanner.scanDocument();
      final images = result.images ?? const <String>[];
      if (images.isEmpty) return null;
      return ScanOutput(imagePaths: images);
    } on PlatformException catch (e) {
      if (e.message?.toLowerCase().contains('cancel') ?? false) return null;
      rethrow;
    } finally {
      await scanner.close();
    }
  }
}
