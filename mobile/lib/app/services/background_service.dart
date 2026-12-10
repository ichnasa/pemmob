import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'api_service.dart';
import 'notification_service.dart';

const String matchCheckTaskName = 'check_lost_found_matches';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      if (task == matchCheckTaskName) {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');
        if (token == null || token.isEmpty) return true;

        final api = ApiService()..setToken(token);
        final res = await api.get('/matches/check');
        final list = res['data'] as List<dynamic>? ?? const [];

        if (list.isNotEmpty) {
          final first = list.first as Map<String, dynamic>;
          await NotificationService().showMatchNotification(
            id: DateTime.now().millisecond,
            title: 'Kandidat Barang Cocok Ditemukan!',
            body:
                '${first['lost_title']} memiliki ${first['matches_count']} kandidat cocok.',
          );
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  });
}

class BackgroundService {
  static Future<void> initialize() async {
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      matchCheckTaskName,
      matchCheckTaskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }
}
