import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  late final Dio _dio;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _sessionKey = 'fSessionId';

  // Base URL from environment
  String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000/api';

  /// Initialize Dio with interceptors
  Future<void> init() async {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Add session ID interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final sessionId = await _secureStorage.read(key: _sessionKey);
          if (sessionId != null && sessionId.isNotEmpty) {
            options.headers['fSessionId'] = sessionId;
          }
          return handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            // Unauthorized - clear session and redirect
            await _clearSession();
            // Could emit event to navigate to login
          }
          return handler.next(error);
        },
      ),
    );
  }

  /// Store session ID after successful login
  Future<void> _storeSessionId(String sessionId) async {
    await _secureStorage.write(key: _sessionKey, value: sessionId);
  }

  Future<void> _clearSession() async {
    await _secureStorage.delete(key: _sessionKey);
  }

  /// Get stored session ID
  Future<String?> getSessionId() async {
    return await _secureStorage.read(key: _sessionKey);
  }

  // ==================== AUTH ====================

  /// Login endpoint
  /// POST /Login
  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    required String role,
  }) async {
    try {
      final response = await _dio.post('/Login', data: {
        'username': username,
        'password': password,
        'role': role,
      });

      final data = response.data;
      if (data['result'] == 1 && data['data'] != null) {
        final sessionId = data['data']['fSessionId'] as String?;
        if (sessionId != null) {
          await _storeSessionId(sessionId);
        }
        return data;
      } else {
        throw ApiException(
          message: data['message'] ?? 'Login failed',
          code: data['result'] ?? -1,
        );
      }
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ==================== MASTERS ====================

  /// Get list of companies
  /// GET /List/Company
  Future<List<dynamic>> getCompanies() async {
    try {
      final response = await _dio.get('/List/Company');
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get products with optional filters
  /// GET /List/Masters/Core_Product
  Future<List<dynamic>> getProducts({
    String? search,
    String? category,
    String? barcode,
  }) async {
    try {
      final queryParameters = <String, dynamic>{};
      if (search != null && search.isNotEmpty) queryParameters['search'] = search;
      if (category != null && category.isNotEmpty) queryParameters['category'] = category;
      if (barcode != null && barcode.isNotEmpty) queryParameters['barcode'] = barcode;

      final response = await _dio.get(
        '/List/Masters/Core_Product',
        queryParameters: queryParameters.isNotEmpty ? queryParameters : null,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get product details by code
  /// GET /Screen/Masters/Core_Product/{code}
  Future<Map<String, dynamic>> getProductDetails(String code) async {
    try {
      final response = await _dio.get('/Screen/Masters/Core_Product/$code');
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get accounts (e.g., customers)
  /// GET /List/Masters/Core_Account
  Future<List<dynamic>> getAccounts({String? accountType}) async {
    try {
      final queryParameters = <String, dynamic>{};
      if (accountType != null) queryParameters['accountType'] = accountType;

      final response = await _dio.get(
        '/List/Masters/Core_Account',
        queryParameters: queryParameters.isNotEmpty ? queryParameters : null,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ==================== TRANSACTIONS ====================

  /// Get sales orders with optional filters
  /// GET /List/Transactions/Sales Orders
  Future<List<dynamic>> getSalesOrders({
    int page = 1,
    String? period, // e.g., 'today', 'week', 'month'
    String? status,
  }) async {
    try {
      final queryParameters = <String, dynamic>{
        'page': page,
      };
      if (period != null) queryParameters['period'] = period;
      if (status != null) queryParameters['status'] = status;

      final response = await _dio.get(
        '/List/Transactions/Sales Orders',
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get single sales order details
  /// GET /Screen/Transactions/Sales Orders/{voucherNo}
  Future<Map<String, dynamic>> getSalesOrderDetails(String voucherNo) async {
    try {
      final response = await _dio.get('/Screen/Transactions/Sales Orders/$voucherNo');
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Create new sales order
  /// POST /Transactions/Sales Orders
  Future<Map<String, dynamic>> createSalesOrder(Map<String, dynamic> orderData) async {
    try {
      final response = await _dio.post('/Transactions/Sales Orders', data: orderData);
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Delete (cancel) sales order
  /// DELETE /Transactions/Sales Orders/{voucherNo}
  Future<void> deleteSalesOrder(String voucherNo) async {
    try {
      await _dio.delete('/Transactions/Sales Orders/$voucherNo');
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ==================== DASHBOARD ====================

  /// Get dashboard alerts and approvals
  /// GET /Screen/Transactions/AlertApprovalCount
  Future<Map<String, dynamic>> getDashboardAlerts() async {
    try {
      final response = await _dio.get('/Screen/Transactions/AlertApprovalCount');
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Get approvals list
  /// GET /Screen/Transactions/Approvals
  Future<List<dynamic>> getApprovals() async {
    try {
      final response = await _dio.get('/Screen/Transactions/Approvals');
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ==================== UTILITY ====================

  /// Get user preferences
  /// GET /utility/preferences
  Future<Map<String, dynamic>> getPreferences() async {
    try {
      final response = await _dio.get('/utility/preferences');
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ==================== REPORTS ====================

  /// Get report data
  /// GET /Reports/pagedata?id=551
  Future<Map<String, dynamic>> getReportData({required int reportId, String? filters}) async {
    try {
      final queryParameters = <String, dynamic>{'id': reportId};
      if (filters != null) queryParameters['filters'] = filters;

      final response = await _dio.get(
        '/Reports/pagedata',
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ==================== HELPERS ====================

  /// Handle successful response
  dynamic _handleResponse(Response response) {
    final data = response.data;
    if (data is Map && data['result'] == 0) {
      throw ApiException(
        message: data['message'] ?? 'Request failed',
        code: data['result'],
      );
    }
    // Successful: return data field if exists, else full response
    if (data is Map && data.containsKey('data')) {
      return data['data'];
    }
    return data;
  }

  /// Handle Dio errors
  ApiException _handleDioError(DioException error) {
    if (error.response != null) {
      final statusCode = error.response!.statusCode;
      final data = error.response!.data;
      String message = 'Network error';

      if (data is Map) {
        message = data['message'] ?? 'Request failed';
      } else if (data is String) {
        message = data;
      } else {
        message = 'Server error (HTTP $statusCode)';
      }

      return ApiException(
        message: message,
        code: statusCode ?? -1,
        response: error.response,
      );
    } else {
      // No response (timeout, no connection)
      return ApiException(
        message: 'No internet connection or request timeout',
        code: -1,
      );
    }
  }
}

/// Custom API exception
class ApiException implements Exception {
  final String message;
  final int code;
  final Response? response;

  ApiException({
    required this.message,
    required this.code,
    this.response,
  });

  @override
  String toString() => 'ApiException(code: $code, message: $message)';
}
