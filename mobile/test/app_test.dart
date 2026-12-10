import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:lost_and_found_kampus/app/controllers/auth_controller.dart';
import 'package:lost_and_found_kampus/app/controllers/report_form_controller.dart';
import 'package:lost_and_found_kampus/app/models/ocr_models.dart';
import 'package:lost_and_found_kampus/app/models/report_model.dart';
import 'package:lost_and_found_kampus/app/services/api_exception.dart';
import 'package:lost_and_found_kampus/app/services/api_service.dart';
import 'package:lost_and_found_kampus/app/services/ocr_parser.dart';
import 'package:lost_and_found_kampus/app/services/ocr_service.dart';
import 'package:lost_and_found_kampus/app/services/report_service.dart';
import 'package:lost_and_found_kampus/app/services/scanner_service.dart';
import 'package:lost_and_found_kampus/app/views/home_view.dart';

class FakeScanner implements ScannerService {
  FakeScanner(this.output);
  final ScanOutput? output;

  @override
  Future<ScanOutput?> scan() async => output;
}

class FakeOcr implements OcrService {
  FakeOcr(this.result);
  final OcrScanResult result;

  @override
  Future<OcrScanResult> recognize(String imagePath) async => result;

  @override
  Future<void> dispose() async {}
}

class FakeReportService extends ReportService {
  FakeReportService({this.reports = const [], this.shouldThrow = false})
      : super(api: ApiService());

  final List<ReportModel> reports;
  final bool shouldThrow;

  @override
  Future<List<ReportModel>> fetchReports({
    String? type,
    String? category,
    String? query,
  }) async {
    if (shouldThrow) {
      throw ApiException('Tidak ada koneksi ke server. Periksa jaringan Anda.');
    }
    return reports;
  }
}

void main() {
  tearDown(Get.reset);

  group('OcrParser (Pengolahan Hasil ML Kit)', () {
    test('mengekstrak NIM, nama, kategori identitas, dan blok sensitif', () {
      const scan = OcrScanResult(
        imagePath: '/tmp/ktm.jpg',
        rawText:
            'KARTU TANDA MAHASISWA\nNIM: 2311016210001\nNama: Budi Santoso\nNIK: 6371012345670001\nAlamat: Jl. Ahmad Yani',
        blocks: [
          OcrBlock(text: 'KARTU TANDA MAHASISWA', left: 10, top: 10, width: 200, height: 20),
          OcrBlock(text: 'NIM: 2311016210001', left: 10, top: 40, width: 180, height: 20),
          OcrBlock(text: 'Nama: Budi Santoso', left: 10, top: 70, width: 180, height: 20),
          OcrBlock(text: 'NIK: 6371012345670001', left: 10, top: 100, width: 200, height: 20),
          OcrBlock(text: 'Alamat: Jl. Ahmad Yani', left: 10, top: 130, width: 200, height: 20),
        ],
        imageWidth: 400,
        imageHeight: 250,
      );

      final entity = OcrParser.parse(scan);
      expect(entity.nim, '2311016210001');
      expect(entity.ownerName, 'Budi Santoso');
      expect(entity.suggestedCategory, 'identitas');
      expect(entity.suggestedTitle, 'KTM - Budi Santoso');
      expect(entity.keywords, containsAll(['2311016210001', 'budi', 'santoso']));
      expect(entity.sensitiveBlockIndices, containsAll([3, 4]));
    });

    test('mendeteksi kategori buku_dokumen tanpa NIM', () {
      const scan = OcrScanResult(
        imagePath: '/tmp/buku.jpg',
        rawText: 'Buku Pemrograman Mobile Flutter\nMilik Siti Aminah',
        blocks: [],
        imageWidth: 300,
        imageHeight: 400,
      );

      final entity = OcrParser.parse(scan);
      expect(entity.nim, isNull);
      expect(entity.suggestedCategory, 'buku_dokumen');
      expect(entity.suggestedTitle, 'Buku Pemrograman Mobile Flutter');
    });
  });

  group('ApiException (Error Handling)', () {
    test('memetakan berbagai tipe DioException ke pesan yang jelas', () {
      final opts = dio.RequestOptions(path: '/reports');

      final timeout = ApiException.fromDio(
        dio.DioException(
          requestOptions: opts,
          type: dio.DioExceptionType.receiveTimeout,
        ),
      );
      expect(timeout.message, contains('Koneksi lambat'));

      final offline = ApiException.fromDio(
        dio.DioException(
          requestOptions: opts,
          type: dio.DioExceptionType.connectionError,
        ),
      );
      expect(offline.message, contains('Tidak ada koneksi'));

      final notFound = ApiException.fromDio(
        dio.DioException(
          requestOptions: opts,
          type: dio.DioExceptionType.badResponse,
          response: dio.Response(requestOptions: opts, statusCode: 404),
        ),
      );
      expect(notFound.statusCode, 404);
      expect(notFound.message, contains('tidak ditemukan'));
    });
  });

  group('ReportFormController (FakeScanner & FakeOcr)', () {
    test('mengisi form otomatis saat scanAndProcess berhasil', () async {
      Get.testMode = true;
      const fakeResult = OcrScanResult(
        imagePath: '/tmp/scan.jpg',
        rawText: 'NIM: 2311016210009\nNama: Andi Wijaya',
        blocks: [
          OcrBlock(text: 'NIM: 2311016210009', left: 0, top: 0, width: 100, height: 20),
        ],
        imageWidth: 200,
        imageHeight: 200,
      );

      final notes = <String>[];
      final controller = ReportFormController(
        api: ApiService(),
        scanner: FakeScanner(const ScanOutput(imagePaths: ['/tmp/scan.jpg'])),
        ocr: FakeOcr(fakeResult),
        onNotify: (t, _) => notes.add(t),
      );

      await controller.scanAndProcess();
      expect(controller.nimC.text, '2311016210009');
      expect(controller.ownerNameC.text, 'Andi Wijaya');
      expect(controller.category.value, 'identitas');
      expect(controller.isScanning.value, isFalse);
      expect(notes, ['OCR Selesai']);
      controller.dispose();
    });

    test('tidak mengubah form jika pemindaian dibatalkan', () async {
      Get.testMode = true;
      final controller = ReportFormController(
        api: ApiService(),
        scanner: FakeScanner(null),
        ocr: FakeOcr(
          const OcrScanResult(
            imagePath: '',
            rawText: '',
            blocks: [],
            imageWidth: 0,
            imageHeight: 0,
          ),
        ),
      );

      await controller.scanAndProcess();
      expect(controller.scanResult.value, isNull);
      expect(controller.titleC.text, isEmpty);
      expect(controller.isScanning.value, isFalse);
      controller.dispose();
    });
  });

  group('HomeView Widget Test (FutureBuilder)', () {
    testWidgets('menampilkan state kosong dan state error dengan tombol Coba Lagi',
        (tester) async {
      final api = Get.put<ApiService>(ApiService());
      Get.put<AuthController>(AuthController(api: api));
      Get.put<ReportService>(FakeReportService(reports: []));

      await tester.pumpWidget(const GetMaterialApp(home: HomeView()));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada laporan yang sesuai.'), findsOneWidget);

      Get.reset();
      final api2 = Get.put<ApiService>(ApiService());
      Get.put<AuthController>(AuthController(api: api2));
      Get.put<ReportService>(FakeReportService(shouldThrow: true));

      await tester.pumpWidget(const GetMaterialApp(home: HomeView()));
      await tester.pumpAndSettle();
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    });
  });
}
