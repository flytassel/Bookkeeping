import 'dart:convert';
import 'package:http/http.dart' as http;

class FeishuService {
  final String appId = 'cli_a700ff6e84b8d00b';
  final String appSecret = 'IEpXUIL8dIm5OU415qyubbjzVXfdErPW';
  final String appToken = 'XpbUbPySZajyocs3Cqmc72RLnid';

  String? _tenantAccessToken;
  DateTime? _tokenExpiry;

  Future<String> getTenantAccessToken() async {
    if (_tenantAccessToken != null &&
        _tokenExpiry != null &&
        _tokenExpiry!.isAfter(DateTime.now())) {
      return _tenantAccessToken!;
    }

    final url = Uri.parse(
        'https://open.feishu.cn/open-apis/auth/v3/tenant_access_token/internal');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json; charset=utf-8'},
      body: jsonEncode({
        'app_id': appId,
        'app_secret': appSecret,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['code'].toString() == '0') {
        _tenantAccessToken = data['tenant_access_token'];
        // Token typically expires in 2 hours (7200 seconds)
        int expireSeconds = 7100;
        if (data['expire'] != null) {
          if (data['expire'] is int) {
            expireSeconds = data['expire'];
          } else if (data['expire'] is String) {
            expireSeconds = int.tryParse(data['expire']) ?? 7100;
          }
        }
        _tokenExpiry = DateTime.now().add(Duration(seconds: expireSeconds));
        return _tenantAccessToken!;
      } else {
        throw Exception('Failed to get token: ${data['msg']}');
      }
    } else {
      throw Exception('Failed to get token: HTTP ${response.statusCode}');
    }
  }

  Future<List<Map<String, dynamic>>> getTables() async {
    final token = await getTenantAccessToken();
    final url = Uri.parse(
        'https://open.feishu.cn/open-apis/bitable/v1/apps/$appToken/tables');

    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=utf-8',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['code'].toString() == '0') {
        final items = data['data']?['items'];
        if (items is List) {
          return items.map((e) => Map<String, dynamic>.from(e)).toList();
        }
        return [];
      } else {
        throw Exception('Failed to get tables: ${data['msg']}');
      }
    } else {
      throw Exception('Failed to get tables: HTTP ${response.statusCode}');
    }
  }

  Future<List<Map<String, dynamic>>> getFields(String tableId) async {
    final token = await getTenantAccessToken();
    final url = Uri.parse(
        'https://open.feishu.cn/open-apis/bitable/v1/apps/$appToken/tables/$tableId/fields');

    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=utf-8',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['code'].toString() == '0') {
        final items = data['data']?['items'];
        if (items is List) {
          return items.map((e) => Map<String, dynamic>.from(e)).toList();
        }
        return [];
      } else {
        throw Exception('Failed to get fields: ${data['msg']}');
      }
    } else {
      throw Exception('Failed to get fields: HTTP ${response.statusCode}');
    }
  }

  Future<List<Map<String, dynamic>>> getRecords(String tableId) async {
    final token = await getTenantAccessToken();
    final url = Uri.parse(
        'https://open.feishu.cn/open-apis/bitable/v1/apps/$appToken/tables/$tableId/records');

    final response = await http.get(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=utf-8',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['code'].toString() == '0') {
        final items = data['data']?['items'];
        if (items is List) {
          return items.map((e) => Map<String, dynamic>.from(e)).toList();
        }
        return [];
      } else {
        throw Exception('Failed to get records: ${data['msg']}');
      }
    } else {
      throw Exception('Failed to get records: HTTP ${response.statusCode}');
    }
  }

  Future<void> addRecord(String tableId, Map<String, dynamic> fields) async {
    final token = await getTenantAccessToken();
    final url = Uri.parse(
        'https://open.feishu.cn/open-apis/bitable/v1/apps/$appToken/tables/$tableId/records');

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode({
        'fields': fields,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['code'].toString() != '0') {
        throw Exception('Failed to add record: ${data['msg']}');
      }
    } else {
      throw Exception('Failed to add record: HTTP ${response.statusCode}');
    }
  }
}
