import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/report_model.dart';

class ApiService {
  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';
  static const String _cacheKey = 'reports_cache';

  Future<List<ReportModel>> fetchReports() async {
    try {
      // Intentamos hacer la petición de red
      final response = await http
          .get(Uri.parse('$_baseUrl/posts'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        // Guardamos exitosamente la copia local
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, response.body);

        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => ReportModel.fromMap(json)).toList();
      } else {
        throw Exception('Error del servidor: ${response.statusCode}');
      }
    } on SocketException {
      // Error de conexión a internet
      return _fetchFromCache();
    } catch (e) {
      // Otros errores (ej. Timeout)
      return _fetchFromCache();
    }
  }

  Future<List<ReportModel>> _fetchFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(_cacheKey);

    if (cachedData != null) {
      final List<dynamic> data = json.decode(cachedData);
      return data.map((json) => ReportModel.fromMap(json)).toList();
    } else {
      throw Exception('No hay conexión a internet y el caché está vacío.');
    }
  }
}
