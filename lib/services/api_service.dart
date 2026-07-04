import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  // Hosted backend URL
  static const String baseUrl = 'https://handauraa.runasp.net/api';
  static const _storage = FlutterSecureStorage();

  static Future<bool> googleLogin(String credential) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'credential': credential}),
      );
      return _processAuthResponse(response);
    } catch (e) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      final success = await _processAuthResponse(response);
      return {
        'success': success,
        'message': success ? 'Success' : _extractErrorMessage(response.body),
      };
    } catch (e) {
      return {'success': false, 'message': 'Network error occurred.'};
    }
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String confirmPassword,
    required String role,
    String? phone,
  }) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/Auth/register'));
      request.fields['name'] = name;
      request.fields['email'] = email;
      request.fields['password'] = password;
      request.fields['confirmPassword'] = confirmPassword;
      request.fields['role'] = role;
      if (phone != null && phone.isNotEmpty) {
        request.fields['phoneNumber'] = phone;
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return {'success': true};
        }
      }
      return {'success': false, 'message': _extractErrorMessage(response.body)};
    } catch (e) {
      return {'success': false, 'message': 'Network error occurred.'};
    }
  }

  static Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/Auth/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'otp': otp}),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return {'success': true};
        }
      }
      return {'success': false, 'message': _extractErrorMessage(response.body)};
    } catch (e) {
      return {'success': false, 'message': 'Network error occurred.'};
    }
  }

  static Future<bool> _processAuthResponse(http.Response response) async {
    print('API Response [${response.statusCode}]: ${response.body}');
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true && data['data'] != null) {
        final authData = data['data'];
        await _storage.write(key: 'token', value: authData['token']);
        await _storage.write(key: 'user', value: jsonEncode(authData));
        await _storage.write(key: 'expiry', value: authData['tokenExpiry']?.toString());
        return true;
      }
    }
    return false;
  }

  static String _extractErrorMessage(String responseBody) {
    try {
      final data = jsonDecode(responseBody);
      if (data['message'] != null) return data['message'];
      if (data['errors'] != null) {
        if (data['errors'] is List) return data['errors'][0];
        if (data['errors'] is Map && data['errors'].isNotEmpty) {
          return data['errors'].values.first.first;
        }
      }
    } catch (_) {}
    return 'Authentication failed.';
  }

  static Future<void> logout() async {
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'user');
    await _storage.delete(key: 'expiry');
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: 'token');
  }
}
