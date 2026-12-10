import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../services/api_service.dart';
import '../services/ocr_service.dart';
import '../services/report_service.dart';
import '../services/scanner_service.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    final api = Get.put<ApiService>(ApiService(), permanent: true);
    Get.put<AuthController>(AuthController(api: api), permanent: true);
    Get.put<ReportService>(ReportService(api: api), permanent: true);
    Get.put<ScannerService>(MlKitScannerService(), permanent: true);
    Get.put<OcrService>(MlKitOcrService(), permanent: true);
  }
}
