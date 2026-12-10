import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/detail_controller.dart';
import '../models/report_model.dart';

class DetailView extends GetView<DetailController> {
  const DetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Get.back(result: controller.hasChanged);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Laporan'),
          actions: [
            if (controller.isOwner) ...[
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') {
                    _confirmDelete(context);
                  } else {
                    controller.updateStatus(value);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'open', child: Text('Tandai Open')),
                  PopupMenuItem(value: 'claimed', child: Text('Tandai Claimed')),
                  PopupMenuItem(value: 'closed', child: Text('Tandai Closed')),
                  PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus Laporan', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ],
        ),
        body: Obx(() {
          final r = controller.report.value;
          final imageUrl = r.fullImageUrl;
          return RefreshIndicator(
            onRefresh: controller.refreshDetail,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => const SizedBox(
                        height: 120,
                        child: Center(child: Icon(Icons.broken_image_outlined, size: 48)),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    Chip(label: Text(r.reportType.toUpperCase())),
                    Chip(label: Text(r.category)),
                    Chip(label: Text(r.status.toUpperCase())),
                  ],
                ),
                const SizedBox(height: 8),
                Text(r.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                _infoRow(Icons.place_outlined, 'Lokasi: ${r.location}'),
                if (r.reporterName != null)
                  _infoRow(Icons.person_outline, 'Pelapor: ${r.reporterName}'),
                if (r.description != null && r.description!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(r.description!),
                ],
                if (r.extractedNim != null ||
                    r.extractedOwnerName != null ||
                    r.keywords != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hasil Olahan ML Kit (OCR)',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const Divider(),
                          if (r.extractedNim != null && r.extractedNim!.isNotEmpty)
                            Text('NIM Terdeteksi: ${r.extractedNim}'),
                          if (r.extractedOwnerName != null &&
                              r.extractedOwnerName!.isNotEmpty)
                            Text('Nama Pemilik: ${r.extractedOwnerName}'),
                          if (r.keywords != null && r.keywords!.isNotEmpty)
                            Text('Kata Kunci: ${r.keywords}'),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _buildMatchesSection(context),
                if (controller.isOwner) ...[
                  const SizedBox(height: 16),
                  _buildClaimsSection(context),
                ],
                if (!controller.isOwner &&
                    r.status != 'claimed' &&
                    r.status != 'closed') ...[
                  const SizedBox(height: 20),
                  Obx(
                    () => FilledButton.icon(
                      onPressed: controller.isBusy.value
                          ? null
                          : () => _askClaimDialog(context),
                      icon: const Icon(Icons.verified_user_outlined),
                      label: const Text('Ajukan Klaim Barang'),
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _buildMatchesSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kandidat Cocok (Auto-Match)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Obx(() {
          if (controller.isLoadingMatches.value) {
            return const LinearProgressIndicator();
          }
          if (controller.matches.isEmpty) {
            return const Text('Belum ada laporan berlawanan yang cocok.');
          }
          return Column(
            children: controller.matches
                .map((m) => _matchTile(context, m))
                .toList(),
          );
        }),
      ],
    );
  }

  Widget _matchTile(BuildContext context, ReportModel m) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Text('${m.matchScore ?? 0}'),
        ),
        title: Text(m.title),
        subtitle: Text('${m.reportType.toUpperCase()} • ${m.location}'),
      ),
    );
  }

  Widget _buildClaimsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pengajuan Klaim Masuk',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Obx(() {
          if (controller.claims.isEmpty) {
            return const Text('Belum ada pengajuan klaim.');
          }
          return Column(
            children: controller.claims.map((c) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${c.claimerName ?? 'Pengguna'} (${c.status.toUpperCase()})',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(c.proofDescription),
                      if (c.status == 'pending') ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  controller.verifyClaim(c.id, 'rejected'),
                              child: const Text('Tolak'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () =>
                                  controller.verifyClaim(c.id, 'approved'),
                              child: const Text('Setujui'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  Future<void> _askClaimDialog(BuildContext context) async {
    final proofC = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajukan Klaim'),
        content: TextField(
          controller: proofC,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Bukti Kepemilikan / Ciri Khusus',
            hintText: 'Contoh: Ada stiker biru di belakang kartu / NIM ...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    if (submitted == true) {
      await controller.submitClaim(proofC.text);
    }
    proofC.dispose();
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: const Text('Laporan yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.deleteReport();
    }
  }
}
