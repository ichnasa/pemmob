import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../models/report_model.dart';
import '../routes/app_routes.dart';
import '../services/report_service.dart';
import 'widgets/error_view.dart';
import 'widgets/report_card.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _service = Get.find<ReportService>();
  final _auth = Get.find<AuthController>();
  final _searchC = TextEditingController();

  String _selectedType = '';
  String _selectedCategory = '';
  late Future<List<ReportModel>> _futureReports;

  static const _typeFilters = {
    '': 'Semua',
    'found': 'Temuan',
    'lost': 'Hilang',
  };

  static const _categoryFilters = {
    '': 'Semua Kategori',
    'identitas': 'Identitas',
    'elektronik': 'Elektronik',
    'buku_dokumen': 'Buku/Dokumen',
    'aksesoris': 'Aksesoris',
    'lainnya': 'Lainnya',
  };

  @override
  void initState() {
    super.initState();
    _futureReports = _load();
  }

  Future<List<ReportModel>> _load() {
    return _service.fetchReports(
      type: _selectedType,
      category: _selectedCategory,
      query: _searchC.text,
    );
  }

  void _reload() {
    setState(() {
      _futureReports = _load();
    });
  }

  Future<void> _onRefresh() async {
    _reload();
    try {
      await _futureReports;
    } catch (_) {
      // Error sudah ditangani FutureBuilder
    }
  }

  Future<void> _openCreateForm() async {
    final created = await Get.toNamed(AppRoutes.reportForm);
    if (created == true) {
      _reload();
    }
  }

  Future<void> _openDetail(ReportModel report) async {
    final changed = await Get.toNamed(AppRoutes.detail, arguments: report);
    if (changed == true) {
      _reload();
    }
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lost & Found Kampus'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: _auth.logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateForm,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Buat Laporan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _searchC,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: 'Cari barang, NIM, atau lokasi...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchC.clear();
                    _reload();
                  },
                ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                ..._typeFilters.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: _selectedType == e.key,
                      onSelected: (_) {
                        _selectedType = e.key;
                        _reload();
                      },
                    ),
                  ),
                ),
                const VerticalDivider(width: 12, indent: 8, endIndent: 8),
                ..._categoryFilters.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(e.value),
                      selected: _selectedCategory == e.key,
                      onSelected: (_) {
                        _selectedCategory = e.key;
                        _reload();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ReportModel>>(
              future: _futureReports,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: snapshot.error.toString(),
                    onRetry: _reload,
                  );
                }
                final reports = snapshot.data ?? [];
                if (reports.isEmpty) {
                  return const Center(
                    child: Text('Belum ada laporan yang sesuai.'),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                    itemCount: reports.length,
                    itemBuilder: (_, i) => ReportCard(
                      report: reports[i],
                      onTap: () => _openDetail(reports[i]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
