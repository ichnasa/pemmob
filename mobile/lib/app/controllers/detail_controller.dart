import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/report_model.dart';
import '../services/report_service.dart';
import 'auth_controller.dart';

class DetailController extends GetxController {
  DetailController({
    required ReportModel initial,
    required this.service,
    required this.auth,
  }) : report = initial.obs;

  final ReportService service;
  final AuthController auth;

  final Rx<ReportModel> report;
  final matches = <ReportModel>[].obs;
  final claims = <ClaimModel>[].obs;
  final isLoadingMatches = false.obs;
  final isBusy = false.obs;
  bool hasChanged = false;

  bool get isOwner {
    final user = auth.currentUser.value;
    if (user == null) return false;
    return user.id == report.value.userId || user.role == 'admin';
  }

  @override
  void onInit() {
    super.onInit();
    loadMatches();
    if (isOwner) loadClaims();
  }

  Future<void> loadMatches() async {
    isLoadingMatches.value = true;
    try {
      matches.assignAll(await service.fetchMatches(report.value.id));
    } catch (_) {
      matches.clear();
    } finally {
      isLoadingMatches.value = false;
    }
  }

  Future<void> loadClaims() async {
    try {
      claims.assignAll(await service.fetchClaims(report.value.id));
    } catch (_) {
      claims.clear();
    }
  }

  Future<void> refreshDetail() async {
    try {
      report.value = await service.fetchDetail(report.value.id);
      await loadMatches();
      if (isOwner) await loadClaims();
    } catch (e) {
      Get.snackbar('Gagal Memuat', e.toString(), snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> submitClaim(String proof) async {
    if (proof.trim().length < 5) {
      Get.snackbar(
        'Validasi',
        'Bukti kepemilikan minimal 5 karakter.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    isBusy.value = true;
    try {
      await service.submitClaim(report.value.id, proof.trim());
      Get.snackbar(
        'Berhasil',
        'Pengajuan klaim dikirim ke pelapor.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> verifyClaim(int claimId, String status) async {
    isBusy.value = true;
    try {
      await service.verifyClaim(claimId, status);
      hasChanged = true;
      await refreshDetail();
      Get.snackbar(
        'Klaim Diperbarui',
        status == 'approved'
            ? 'Klaim disetujui, status laporan menjadi CLAIMED.'
            : 'Klaim ditolak.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Gagal', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> updateStatus(String status) async {
    isBusy.value = true;
    try {
      report.value = await service.updateStatus(report.value.id, status);
      hasChanged = true;
      Get.snackbar(
        'Status Diperbarui',
        'Status laporan sekarang $status',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Gagal', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isBusy.value = false;
    }
  }

  Future<void> deleteReport() async {
    isBusy.value = true;
    try {
      await service.deleteReport(report.value.id);
      hasChanged = true;
      Get.back(result: true);
      Get.snackbar('Dihapus', 'Laporan berhasil dihapus.', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Gagal Menghapus', e.toString(), snackPosition: SnackPosition.BOTTOM);
    } finally {
      isBusy.value = false;
    }
  }
}
