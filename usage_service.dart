import 'package:cloud_functions/cloud_functions.dart';
class UsageInfo {
  const UsageInfo({required this.used, required this.limit, required this.premium});
  final int used, limit;
  final bool premium;
  int get remaining => (limit - used).clamp(0, limit);
  bool get allowed => premium || remaining > 0;
}
class UsageService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  Future<UsageInfo> status() async {
    final r = await _functions.httpsCallable('getUsageStatus').call();
    final m = Map<String, dynamic>.from(r.data as Map);
    return UsageInfo(used: (m['freeUsed'] as num?)?.toInt() ?? 0,
      limit: (m['freeLimit'] as num?)?.toInt() ?? 5, premium: m['premium'] == true);
  }
  Future<UsageInfo> recordSuccess(String id, String type) async {
    final r = await _functions.httpsCallable('recordSuccessfulConversion').call(
      {'operationId': id, 'operationType': type});
    final m = Map<String, dynamic>.from(r.data as Map);
    return UsageInfo(used: (m['freeUsed'] as num?)?.toInt() ?? 0,
      limit: (m['freeLimit'] as num?)?.toInt() ?? 5, premium: m['premium'] == true);
  }
}
