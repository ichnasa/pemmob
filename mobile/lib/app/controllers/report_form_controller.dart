import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/ocr_models.dart';
import '../services/api_service.dart';
import '../services/ocr_parser.dart';
import '../services/ocr_service.dart';
import '../services/scanner_service.dart';

class ReportFormController extends GetxController {
  ReportFormController({
    required this.api,
    required this.scanner,
    required this.ocr,
    this.onNotify,
  });

  final ApiService api;
  final ScannerService scanner;
  final OcrService ocr;
  final void Function(String title, String message)? onNotify;

  final reportType = 'found'.obs;
  final category = 'lainnya'.obs;
  final isScanning = false.obs;
  final isSubmitting = false.obs;
  final showBoxes = true.obs;
  final maskSensitive = true.obs;

  final scanResult = Rxn<OcrScanResult>();
  final sensitiveIndices = <int>{}.obs;

  final titleC = TextEditingController();
  final locationC = TextEditingController();
  final descriptionC = TextEditingController();
  final nimC = TextEditingController();
  final ownerNameC = TextEditingController();
  final keywordsC = TextEditingController();
  final rawOcrC = TextEditingController();

  Future<void> scanAndProcess() async {
    if (isScanning.value) return;
    isScanning.value = true;
    try {
      final output = await scanner.scan();
      if (output == null || output.imagePaths.isEmpty) return;

      final result = await ocr.recognize(output.imagePaths.first);
      scanResult.value = result;
      rawOcrC.text = result.rawText;

      final extracted = OcrParser.parse(result);
      sensitiveIndices.assignAll(extracted.sensitiveBlockIndices);

      if (titleC.text.trim().isEmpty && extracted.suggestedTitle.isNotEmpty) {
        titleC.text = extracted.suggestedTitle;
      }
      category.value = extracted.suggestedCategory;
      if (extracted.nim != null) nimC.text = extracted.nim!;
      if (extracted.ownerName != null) ownerNameC.text = extracted.ownerName!;
      if (extracted.keywords.isNotEmpty) {
        keywordsC.text = extracted.keywordsJoined;
      }

      const title = 'OCR Selesai';
      final msg = extracted.nim != null
          ? 'NIM ${extracted.nim} berhasil diekstrak otomatis.'
          : 'Teks berhasil dibaca dan diolah ke formulir.';
      if (onNotify != null) {
        onNotify!(title, msg);
      } else {
        Get.snackbar(
          title,
          msg,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.teal,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Pemindaian Gagal',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isScanning.value = false;
    }
  }

  Future<void> submit() async {
    if (titleC.text.trim().length < 3 || locationC.text.trim().length < 2) {
      Get.snackbar(
        'Validasi',
        'Judul (min. 3 huruf) dan lokasi wajib diisi.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    isSubmitting.value = true;
    try {
      final fields = <String, dynamic>{
        'report_type': reportType.value,
        'title': titleC.text.trim(),
        'category': category.value,
        'location': locationC.text.trim(),
        'description': descriptionC.text.trim(),
        'ocr_raw_text': rawOcrC.text.trim(),
        'extracted_nim': nimC.text.trim(),
        'extracted_owner_name': ownerNameC.text.trim(),
        'keywords': keywordsC.text.trim(),
      };

      final imagePath = scanResult.value?.imagePath;
      if (imagePath != null && imagePath.isNotEmpty) {
        fields['image'] = await dio.MultipartFile.fromFile(
          imagePath,
          filename: 'scan_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
      }

      final res = await api.post(
        '/reports',
        data: dio.FormData.fromMap(fields),
      );
      final data = res['data'] as Map<String, dynamic>;
      final matchCount = data['matched_candidates_count'] as int? ?? 0;

      Get.back(result: true);
      Get.snackbar(
        'Laporan Tersimpan',
        matchCount > 0
            ? 'Ditemukan $matchCount kandidat laporan yang cocok!'
            : 'Laporan berhasil dikirim.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Mengirim',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    titleC.dispose();
    locationC.dispose();
    descriptionC.dispose();
    nimC.dispose();
    ownerNameC.dispose();
    keywordsC.dispose();
    rawOcrC.dispose();
    super.onClose();
  }
}
