import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/report_data.dart';

final reportsProvider = FutureProvider<ReportData>((ref) async {
  final api = ref.read(apiClientProvider);
  return api.get(
    ApiConstants.reportsSummary,
    fromJson: (data) => ReportData.fromJson(data),
  );
});
