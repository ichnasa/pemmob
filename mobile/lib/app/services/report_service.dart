import '../models/report_model.dart';
import 'api_service.dart';

class ReportService {
  ReportService({required this.api});

  final ApiService api;

  Future<List<ReportModel>> fetchReports({
    String? type,
    String? category,
    String? query,
  }) async {
    final params = <String, dynamic>{};
    if (type != null && type.isNotEmpty) params['type'] = type;
    if (category != null && category.isNotEmpty) params['category'] = category;
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();

    final res = await api.get('/reports', queryParameters: params);
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .map((e) => ReportModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReportModel> fetchDetail(int id) async {
    final res = await api.get('/reports/$id');
    return ReportModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<List<ReportModel>> fetchMatches(int id) async {
    final res = await api.get('/reports/$id/matches');
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .map((e) => ReportModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReportModel> updateStatus(int id, String status) async {
    final res = await api.put('/reports/$id', data: {'status': status});
    return ReportModel.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteReport(int id) async {
    await api.delete('/reports/$id');
  }

  Future<void> submitClaim(int reportId, String proof) async {
    await api.post(
      '/reports/$reportId/claims',
      data: {'proof_description': proof},
    );
  }

  Future<List<ClaimModel>> fetchClaims(int reportId) async {
    final res = await api.get('/reports/$reportId/claims');
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .map((e) => ClaimModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> verifyClaim(int claimId, String status) async {
    await api.put('/claims/$claimId', data: {'status': status});
  }
}
