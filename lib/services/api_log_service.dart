import 'package:flutter/foundation.dart';

class ApiLogEntry {
  final String method;
  final String endpoint;
  final dynamic data;
  final DateTime timestamp;
  final bool isError;

  ApiLogEntry({
    required this.method,
    required this.endpoint,
    this.data,
    required this.timestamp,
    this.isError = false,
  });
}

class ApiLogService extends ChangeNotifier {
  final List<ApiLogEntry> _logs = [];

  List<ApiLogEntry> get logs => List.unmodifiable(_logs.reversed);

  void addLog({
    required String method,
    required String endpoint,
    dynamic data,
    bool isError = false,
  }) {
    _logs.add(ApiLogEntry(
      method: method,
      endpoint: endpoint,
      data: data,
      timestamp: DateTime.now(),
      isError: isError,
    ));
    if (_logs.length > 50) _logs.removeAt(0); // Mantener solo los últimos 50
    notifyListeners();
  }

  void clear() {
    _logs.clear();
    notifyListeners();
  }
}

final apiLogService = ApiLogService();
