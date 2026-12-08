import 'dart:convert';

import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';

// =============================================================================
// Tiện ích dùng chung cho Inspector
// =============================================================================

/// Các hàm tiện ích dùng chung cho cả danh sách và chi tiết.
class _InspectorUtils {
  _InspectorUtils._();

  /// Format JSON đẹp (có indent).
  static String formatJson(dynamic data) {
    if (data == null) return 'null';
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return data.toString();
    }
  }

  /// Format JSON compact (không indent) — dùng cho cURL.
  static String formatJsonCompact(dynamic data) {
    if (data == null) return 'null';
    try {
      return const JsonEncoder().convert(data);
    } catch (_) {
      return data.toString();
    }
  }

  /// Tính kích thước hiển thị (B / KB / MB).
  static String formatSize(dynamic data) {
    if (data == null) return '0 B';
    try {
      final bytes = jsonEncode(data).length;
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) {
        return '${(bytes / 1024).toStringAsFixed(1)} KB';
      }
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } catch (_) {
      return '0 B';
    }
  }

  /// Copy text vào clipboard + hiện snackbar.
  static void copyToClipboard(String text, {String label = 'Copied'}) {
    Clipboard.setData(ClipboardData(text: text));
    Get.snackbar(
      label,
      'Đã sao chép vào clipboard',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green,
      colorText: Colors.white,
      duration: const Duration(seconds: 1),
    );
  }

  /// Tạo lệnh cURL từ HttpCall.
  static String generateCurl(HttpCall call) {
    final buf = StringBuffer('curl -X ${call.method.toUpperCase()}');
    buf.write(' "${call.url}"');

    // Thêm headers (bỏ qua các header tự động)
    for (final entry in call.requestHeaders.entries) {
      final key = entry.key.toLowerCase();
      if (key == 'content-length' || key == 'host' || key == 'connection') {
        continue;
      }
      buf.write(' \\\n  -H "${entry.key}: ${entry.value}"');
    }

    // Thêm body data
    if (call.requestData != null) {
      if (call.requestData is Map || call.requestData is List) {
        buf.write(' \\\n  -H "Content-Type: application/json"');
        buf.write(" \\\n  -d '${formatJsonCompact(call.requestData)}'");
      } else {
        buf.write(' \\\n  -d "${call.requestData}"');
      }
    }

    return buf.toString();
  }

  /// Copy lệnh cURL vào clipboard.
  static void copyCurl(HttpCall call) {
    copyToClipboard(generateCurl(call), label: 'cURL Copied');
  }

  /// Chia sẻ chi tiết 1 request.
  static void shareCall(HttpCall call) {
    final buf = StringBuffer()
      ..writeln('HTTP Call Details')
      ..writeln('================')
      ..writeln('URL: ${call.url}')
      ..writeln('Method: ${call.method}')
      ..writeln('Status: ${call.statusCode ?? 'PENDING'}')
      ..writeln('Duration: ${call.duration ?? 0}ms')
      ..writeln('Time: ${call.requestTime}');

    if (call.error != null) buf.writeln('Error: ${call.error}');

    buf.writeln('\nRequest Headers:');
    call.requestHeaders.forEach((k, v) => buf.writeln('  $k: $v'));

    if (call.requestData != null) {
      buf.writeln('\nRequest Data:');
      buf.writeln(formatJson(call.requestData));
    }
    if (call.responseHeaders != null) {
      buf.writeln('\nResponse Headers:');
      call.responseHeaders!.forEach((k, v) => buf.writeln('  $k: $v'));
    }
    if (call.responseData != null) {
      buf.writeln('\nResponse Data:');
      buf.writeln(formatJson(call.responseData));
    }

    SharePlus.instance.share(ShareParams(text: buf.toString(), subject: 'HTTP Call: ${call.method} ${call.url}'));
  }

  /// Chia sẻ toàn bộ log.
  static void shareAllLogs(List<HttpCall> calls) {
    if (calls.isEmpty) return;

    final buf = StringBuffer()
      ..writeln('HTTP Inspector Logs')
      ..writeln('Generated: ${DateTime.now()}')
      ..writeln('Total calls: ${calls.length}')
      ..writeln('=' * 50);

    for (int i = 0; i < calls.length; i++) {
      final call = calls[i];
      buf.writeln();
      buf.writeln('Call #${i + 1}');
      buf.writeln('URL: ${call.url}');
      buf.writeln('Method: ${call.method}');
      buf.writeln('Status: ${call.statusCode ?? 'PENDING'}');
      buf.writeln('Duration: ${call.duration ?? 0}ms');
      buf.writeln('Time: ${call.requestTime}');
      if (call.error != null) buf.writeln('Error: ${call.error}');
      buf.writeln('-' * 30);
    }

    SharePlus.instance.share(ShareParams(text: buf.toString(), subject: 'HTTP Inspector Logs'));
  }

  /// Export chi tiết toàn bộ log (bao gồm headers, data).
  static void exportLogs(List<HttpCall> calls) {
    if (calls.isEmpty) return;

    final buf = StringBuffer()
      ..writeln('HTTP Inspector Export')
      ..writeln('Exported: ${DateTime.now()}')
      ..writeln('Total calls: ${calls.length}')
      ..writeln('=' * 80);

    for (int i = 0; i < calls.length; i++) {
      final call = calls[i];
      buf.writeln();
      buf.writeln('CALL #${i + 1}');
      buf.writeln('URL: ${call.url}');
      buf.writeln('Method: ${call.method}');
      buf.writeln('Status: ${call.statusCode ?? 'PENDING'} (${call.statusText})');
      buf.writeln('Host: ${call.host ?? 'Unknown'}');
      buf.writeln('Duration: ${call.duration ?? 0}ms');
      buf.writeln('Request Size: ${call.requestSize ?? 0} bytes');
      buf.writeln('Response Size: ${call.responseSize ?? 0} bytes');
      buf.writeln('Time: ${call.requestTime}');

      if (call.tags != null && call.tags!.isNotEmpty) {
        buf.writeln('Tags: ${call.tags!.join(', ')}');
      }
      if (call.queryParameters != null && call.queryParameters!.isNotEmpty) {
        buf.writeln('Query Parameters:');
        call.queryParameters!.forEach((k, v) => buf.writeln('  $k: $v'));
      }
      if (call.error != null) buf.writeln('Error: ${call.error}');

      buf.writeln('Request Headers:');
      call.requestHeaders.forEach((k, v) => buf.writeln('  $k: $v'));

      if (call.requestData != null) {
        buf.writeln('Request Data:');
        buf.writeln(formatJson(call.requestData));
      }
      if (call.responseHeaders != null && call.responseHeaders!.isNotEmpty) {
        buf.writeln('Response Headers:');
        call.responseHeaders!.forEach((k, v) => buf.writeln('  $k: $v'));
      }
      if (call.responseData != null) {
        buf.writeln('Response Data:');
        buf.writeln(formatJson(call.responseData));
      }
      buf.writeln('-' * 80);
    }

    SharePlus.instance.share(ShareParams(
      text: buf.toString(),
      subject: 'HTTP Inspector Export - ${calls.length} calls',
    ));
  }

  /// Icon theo HTTP method.
  static IconData methodIcon(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
        return Icons.download;
      case 'POST':
        return Icons.upload;
      case 'PUT':
        return Icons.edit;
      case 'DELETE':
        return Icons.delete;
      case 'PATCH':
        return Icons.build;
      default:
        return Icons.http;
    }
  }

  /// Màu theo tag.
  static Color tagColor(String tag) {
    switch (tag.toUpperCase()) {
      case 'SUCCESS':
      case 'FAST':
      case 'POST':
        return Colors.green;
      case 'ERROR':
      case 'CLIENT_ERROR':
      case 'SERVER_ERROR':
      case 'DELETE':
        return Colors.red;
      case 'REDIRECT':
      case 'NORMAL':
      case 'GET':
        return Colors.blue;
      case 'PENDING':
      case 'SLOW':
      case 'VERY_SLOW':
      case 'PUT':
        return Colors.orange;
      case 'JSON':
      case 'PATCH':
        return Colors.purple;
      case 'XML':
        return Colors.indigo;
      case 'FORM':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  /// Widget PopupMenuItem dùng chung.
  static PopupMenuItem<String> buildPopupItem({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 16),
          ],
        ),
      ),
    );
  }

  /// Format thời gian HH:mm:ss.
  static String formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}:'
        '${dt.second.toString().padLeft(2, '0')}';
  }
}

// =============================================================================
// Custom TextSelectionControls — ẩn toolbar, chỉ giữ copy
// =============================================================================

class _CustomTextSelectionControls extends MaterialTextSelectionControls {
  @override
  Widget buildToolbar(
    BuildContext context,
    Rect globalEditableRegion,
    double textLineHeight,
    Offset selectionMidpoint,
    List<TextSelectionPoint> endpoints,
    TextSelectionDelegate delegate,
    ValueListenable<ClipboardStatus>? clipboardStatus,
    Offset? lastSecondaryTapDownPosition,
  ) {
    return const SizedBox.shrink();
  }

  @override
  bool canCopy(TextSelectionDelegate delegate) => true;

  @override
  void handleCopy(TextSelectionDelegate delegate, [ClipboardData? data]) {
    final text = delegate.textEditingValue.selection
        .textInside(delegate.textEditingValue.text);
    if (text.isNotEmpty) {
      _InspectorUtils.copyToClipboard(text);
    }
  }
}

// =============================================================================
// Model: HttpCall — Lưu thông tin 1 lần gọi API
// =============================================================================

class HttpCall {
  final String id;
  final String url;
  final String method;
  final DateTime requestTime;
  final Map<String, dynamic> requestHeaders;
  final dynamic requestData;

  DateTime? responseTime;
  int? statusCode;
  Map<String, dynamic>? responseHeaders;
  dynamic responseData;
  String? error;
  int? duration;

  // Thông tin nâng cao
  int? requestSize;
  int? responseSize;
  String? contentType;
  String? host;
  Map<String, String>? queryParameters;
  List<String>? tags;

  HttpCall({
    required this.id,
    required this.url,
    required this.method,
    required this.requestTime,
    required this.requestHeaders,
    this.requestData,
  }) {
    _extractInfo();
  }

  /// Trích xuất thông tin từ URL và headers.
  void _extractInfo() {
    try {
      final uri = Uri.parse(url);
      host = uri.host;
      queryParameters = uri.queryParameters;
    } catch (_) {}

    contentType = requestHeaders['content-type']?.toString() ??
        requestHeaders['Content-Type']?.toString();

    if (requestData != null) {
      try {
        requestSize = jsonEncode(requestData).length;
      } catch (_) {
        requestSize = requestData.toString().length;
      }
    }

    tags = _buildTags();
  }

  /// Cập nhật khi nhận response thành công.
  void updateResponseInfo(dio.Response response) {
    responseTime = DateTime.now();
    statusCode = response.statusCode;
    responseHeaders = response.headers.map;
    responseData = response.data;
    duration = responseTime!.difference(requestTime).inMilliseconds;

    if (responseData != null) {
      try {
        responseSize = jsonEncode(responseData).length;
      } catch (_) {
        responseSize = responseData.toString().length;
      }
    }

    tags = _buildTags();
  }

  /// Cập nhật khi gặp lỗi.
  void updateErrorInfo(dio.DioException err) {
    responseTime = DateTime.now();
    statusCode = err.response?.statusCode ?? 0;
    responseHeaders = err.response?.headers.map ?? {};
    responseData = err.response?.data ?? err.message;
    error = err.message;
    duration = responseTime!.difference(requestTime).inMilliseconds;
    tags = _buildTags();
  }

  // --- Trạng thái ---

  bool get isSuccess =>
      statusCode != null && statusCode! >= 200 && statusCode! < 300;
  bool get isRedirect =>
      statusCode != null && statusCode! >= 300 && statusCode! < 400;
  bool get isClientError =>
      statusCode != null && statusCode! >= 400 && statusCode! < 500;
  bool get isServerError => statusCode != null && statusCode! >= 500;
  bool get isError => error != null || isClientError || isServerError;
  bool get isPending => responseTime == null;

  Color get statusColor {
    if (isPending) return Colors.orange;
    if (isSuccess) return Colors.green;
    if (isRedirect) return Colors.blue;
    if (isClientError) return Colors.orange;
    if (isServerError) return Colors.red;
    return Colors.grey;
  }

  String get statusText {
    if (isPending) return 'PENDING';
    if (isSuccess) return 'SUCCESS';
    if (isRedirect) return 'REDIRECT';
    if (isClientError) return 'CLIENT ERROR';
    if (isServerError) return 'SERVER ERROR';
    return 'UNKNOWN';
  }

  /// Lấy endpoint (phần cuối URL).
  String get endpoint {
    final parts = url.split('/');
    return parts.last.isEmpty ? parts[parts.length - 2] : parts.last;
  }

  /// Tạo danh sách tag mô tả request.
  List<String> _buildTags() {
    final list = <String>[method.toUpperCase()];

    if (contentType != null) {
      if (contentType!.contains('json')) list.add('JSON');
      if (contentType!.contains('xml')) list.add('XML');
      if (contentType!.contains('form')) list.add('FORM');
      if (contentType!.contains('multipart')) list.add('MULTIPART');
    }

    if (statusCode != null) {
      if (statusCode! >= 200 && statusCode! < 300) list.add('SUCCESS');
      if (statusCode! >= 300 && statusCode! < 400) list.add('REDIRECT');
      if (statusCode! >= 400 && statusCode! < 500) list.add('CLIENT_ERROR');
      if (statusCode! >= 500) list.add('SERVER_ERROR');
    }

    if (duration != null) {
      if (duration! < 100) {
        list.add('FAST');
      } else if (duration! < 1000) {
        list.add('NORMAL');
      } else if (duration! < 5000) {
        list.add('SLOW');
      } else {
        list.add('VERY_SLOW');
      }
    }

    if (responseSize != null) {
      if (responseSize! < 1024) {
        list.add('SMALL');
      } else if (responseSize! < 100 * 1024) {
        list.add('MEDIUM');
      } else {
        list.add('LARGE');
      }
    }

    return list;
  }
}

// =============================================================================
// Controller: HttpInspector — Quản lý danh sách API call
// =============================================================================

class HttpInspector extends GetxController {
  static HttpInspector? _instance;
  static HttpInspector get instance => _instance ??= HttpInspector();

  final RxList<HttpCall> _calls = <HttpCall>[].obs;
  final RxList<HttpCall> _filteredCalls = <HttpCall>[].obs;
  final RxString _searchQuery = ''.obs;
  final RxString _statusFilter = 'ALL'.obs;
  final RxString _methodFilter = 'ALL'.obs;

  List<HttpCall> get calls =>
      _filteredCalls.isEmpty ? _calls : _filteredCalls;
  List<HttpCall> get allCalls => _calls;
  String get searchQuery => _searchQuery.value;
  String get statusFilter => _statusFilter.value;
  String get methodFilter => _methodFilter.value;

  bool _isShakeEnabled = true;
  bool _isListening = false;

  /// Bật/tắt lắc máy để mở inspector.
  void enableShakeToOpen({bool enable = true}) {
    _isShakeEnabled = enable;
    if (enable && !_isListening) _startShakeDetection();
  }

  void _startShakeDetection() {
    if (_isListening) return;
    _isListening = true;

    accelerometerEventStream().listen((event) {
      final acceleration = event.x.abs() + event.y.abs() + event.z.abs();
      if (acceleration > 25 && _isShakeEnabled) showInspector();
    });
  }

  /// Ghi log request mới.
  void logRequest(dio.RequestOptions request, {dynamic data}) {
    if (!kDebugMode) return;

    final call = HttpCall(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      url: request.uri.toString(),
      method: request.method,
      requestTime: DateTime.now(),
      requestHeaders: request.headers,
      requestData: data,
    );

    _calls.insert(0, call);
    // Giới hạn tối đa 100 request
    if (_calls.length > 100) _calls.removeRange(100, _calls.length);
    _applyFilters();
  }

  /// Ghi log response thành công.
  void logResponse(dio.Response response) {
    if (!kDebugMode) return;
    final call = _findPendingCall(
      response.requestOptions.uri.toString(),
      response.requestOptions.method,
    );
    call?.updateResponseInfo(response);
  }

  /// Ghi log lỗi.
  void logError(dio.DioException error) {
    if (!kDebugMode) return;
    final call = _findPendingCall(
      error.requestOptions.uri.toString(),
      error.requestOptions.method,
    );
    call?.updateErrorInfo(error);
  }

  /// Tìm request đang chờ response (chưa có responseTime).
  HttpCall? _findPendingCall(String url, String method) {
    return _calls.firstWhereOrNull(
      (c) => c.url == url && c.method == method && c.responseTime == null,
    );
  }

  /// Mở màn hình inspector.
  void showInspector() {
    if (Get.context != null) Get.to(() => HttpInspectorScreen());
  }

  /// Xoá toàn bộ log.
  void clearLogs() {
    _calls.clear();
    _filteredCalls.clear();
  }

  // --- Bộ lọc ---

  void searchCalls(String query) {
    _searchQuery.value = query;
    _applyFilters();
  }

  void filterByStatus(String status) {
    _statusFilter.value = status;
    _applyFilters();
  }

  void filterByMethod(String method) {
    _methodFilter.value = method;
    _applyFilters();
  }

  void _applyFilters() {
    var filtered = List<HttpCall>.from(_calls);

    // Lọc theo từ khoá tìm kiếm
    if (_searchQuery.value.isNotEmpty) {
      final q = _searchQuery.value.toLowerCase();
      filtered = filtered
          .where(
            (c) =>
                c.url.toLowerCase().contains(q) ||
                c.method.toLowerCase().contains(q) ||
                (c.statusCode?.toString().contains(q) ?? false) ||
                (c.host?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }

    // Lọc theo trạng thái
    if (_statusFilter.value != 'ALL') {
      filtered = filtered.where((c) {
        switch (_statusFilter.value) {
          case 'SUCCESS':
            return c.isSuccess;
          case 'ERROR':
            return c.isError;
          case 'PENDING':
            return c.isPending;
          case 'REDIRECT':
            return c.isRedirect;
          default:
            return true;
        }
      }).toList();
    }

    // Lọc theo HTTP method
    if (_methodFilter.value != 'ALL') {
      filtered = filtered.where((c) => c.method == _methodFilter.value).toList();
    }

    _filteredCalls.value = filtered;
  }

  /// Thống kê tổng quan.
  Map<String, int> getStatistics() {
    final withDuration = _calls.where((c) => c.duration != null);
    return {
      'total': _calls.length,
      'success': _calls.where((c) => c.isSuccess).length,
      'error': _calls.where((c) => c.isError).length,
      'pending': _calls.where((c) => c.isPending).length,
      'avgDuration': withDuration.isNotEmpty
          ? (withDuration.map((c) => c.duration!).reduce((a, b) => a + b) /
                  withDuration.length)
              .round()
          : 0,
    };
  }
}

// =============================================================================
// Màn hình: Danh sách HTTP calls
// =============================================================================

class HttpInspectorScreen extends StatelessWidget {
  final HttpInspector inspector = HttpInspector.instance;

  HttpInspectorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8F9FA), Color(0xFFE9ECEF), Color(0xFFF8F9FA)],
            stops: [0.0, 0.3, 1.0],
          ),
        ),
        child: Obx(() {
          if (inspector.calls.isEmpty) return _buildEmptyState();
          return _buildCallList();
        }),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.green,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.bug_report, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('HTTP Inspector',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      actions: [
        Obx(
          () => Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${inspector.calls.length}',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: () => _showSearchAndFilter(context),
        ),
        IconButton(
          icon: const Icon(Icons.share),
          onPressed: () => _InspectorUtils.shareAllLogs(inspector.calls),
        ),
        PopupMenuButton<String>(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.more_horiz, color: Colors.white, size: 20),
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 8,
          offset: const Offset(0, 8),
          onSelected: (value) {
            switch (value) {
              case 'stats':
                _showStatistics(context);
                break;
              case 'export':
                _InspectorUtils.exportLogs(inspector.allCalls);
                break;
              case 'clear':
                _showClearDialog(context);
                break;
            }
          },
          itemBuilder: (_) => [
            _InspectorUtils.buildPopupItem(
                value: 'stats',
                icon: Icons.analytics,
                title: 'Thống kê',
                subtitle: 'Xem thống kê API calls',
                color: Colors.blue),
            _InspectorUtils.buildPopupItem(
                value: 'export',
                icon: Icons.file_download,
                title: 'Xuất log',
                subtitle: 'Xuất toàn bộ HTTP calls',
                color: Colors.green),
            _InspectorUtils.buildPopupItem(
                value: 'clear',
                icon: Icons.clear_all,
                title: 'Xoá tất cả',
                subtitle: 'Xoá toàn bộ log',
                color: Colors.red),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.http, size: 64, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          const Text('Chưa có HTTP call nào',
              style: TextStyle(
                  color: Colors.grey,
                  fontSize: 18,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          const Text('Gọi API để xem log tại đây',
              style: TextStyle(color: Colors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildCallList() {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: inspector.calls.length,
      itemBuilder: (_, index) => _buildCallItem(inspector.calls[index]),
    );
  }

  Widget _buildCallItem(HttpCall call) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                  color: call.statusColor.withOpacity(0.6), width: 3),
            ),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: _buildMethodBadge(call),
            title: _buildCallTitle(call),
            subtitle: _buildCallSubtitle(call),
            trailing: _buildCallMenu(call),
            onTap: () => Get.to(() => HttpCallDetailScreen(call: call)),
          ),
        ),
      ),
    );
  }

  Widget _buildMethodBadge(HttpCall call) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: call.statusColor.withOpacity(0.1),
        shape: BoxShape.circle,
        border:
            Border.all(color: call.statusColor.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_InspectorUtils.methodIcon(call.method),
              color: call.statusColor, size: 24),
          const SizedBox(height: 4),
          Text(call.method,
              style: TextStyle(
                  color: call.statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildCallTitle(HttpCall call) {
    return Row(
      children: [
        Expanded(
          child: Text(call.endpoint,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: call.statusColor.withOpacity(0.8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            call.statusCode?.toString() ?? 'PENDING',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildCallSubtitle(HttpCall call) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(call.url,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
            const SizedBox(width: 4),
            Text(_InspectorUtils.formatTime(call.requestTime),
                style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const SizedBox(width: 16),
            Icon(Icons.timer, size: 14, color: Colors.grey[500]),
            const SizedBox(width: 4),
            Text('${call.duration ?? 0}ms',
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500)),
            if (call.error != null) ...[
              const SizedBox(width: 16),
              Icon(Icons.error_outline, size: 14, color: Colors.red[400]),
              const SizedBox(width: 4),
              Text('Error',
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.red[400],
                      fontWeight: FontWeight.w500)),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (call.tags != null && call.tags!.isNotEmpty)
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: call.tags!.take(3).map((tag) {
              final color = _InspectorUtils.tagColor(tag);
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: color.withOpacity(0.3), width: 0.5),
                ),
                child: Text(tag,
                    style: TextStyle(
                        fontSize: 9,
                        color: color,
                        fontWeight: FontWeight.w600)),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildCallMenu(HttpCall call) {
    return PopupMenuButton<String>(
      icon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child:
            Icon(Icons.more_horiz, color: Colors.grey.shade600, size: 20),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 8,
      offset: const Offset(0, 8),
      onSelected: (value) {
        switch (value) {
          case 'detail':
            Get.to(() => HttpCallDetailScreen(call: call));
            break;
          case 'curl':
            _InspectorUtils.copyCurl(call);
            break;
          case 'url':
            _InspectorUtils.copyToClipboard(call.url);
            break;
        }
      },
      itemBuilder: (_) => [
        _InspectorUtils.buildPopupItem(
            value: 'detail',
            icon: Icons.info_outline,
            title: 'Chi tiết',
            subtitle: 'Xem đầy đủ request/response',
            color: Colors.blue),
        _InspectorUtils.buildPopupItem(
            value: 'curl',
            icon: Icons.terminal,
            title: 'Copy cURL',
            subtitle: 'Dùng cho Postman/terminal',
            color: Colors.green),
        _InspectorUtils.buildPopupItem(
            value: 'url',
            icon: Icons.link,
            title: 'Copy URL',
            subtitle: 'Chỉ copy endpoint',
            color: Colors.orange),
      ],
    );
  }

  // --- Dialog ---

  void _showSearchAndFilter(BuildContext context) {
    Get.bottomSheet(
      Container(
        height: 400,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.search, color: Colors.blue),
                      const SizedBox(width: 8),
                      const Text('Tìm kiếm & Lọc',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          inspector.searchCalls('');
                          inspector.filterByStatus('ALL');
                          inspector.filterByMethod('ALL');
                          Get.back();
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Tìm theo URL, method, status...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: inspector.searchCalls,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown(
                          label: 'Status',
                          items: [
                            'ALL',
                            'SUCCESS',
                            'ERROR',
                            'PENDING',
                            'REDIRECT'
                          ],
                          valueGetter: () => inspector.statusFilter,
                          onChanged: (v) => inspector.filterByStatus(v!),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDropdown(
                          label: 'Method',
                          items: [
                            'ALL',
                            'GET',
                            'POST',
                            'PUT',
                            'DELETE',
                            'PATCH'
                          ],
                          valueGetter: () => inspector.methodFilter,
                          onChanged: (v) => inspector.filterByMethod(v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Get.back(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Áp dụng'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required List<String> items,
    required String Function() valueGetter,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Obx(
          () => DropdownButtonFormField<String>(
            value: valueGetter(),
            decoration: InputDecoration(
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            items: items
                .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  void _showStatistics(BuildContext context) {
    final stats = inspector.getStatistics();
    Get.dialog(
      AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.analytics, color: Colors.blue[600]),
            const SizedBox(width: 8),
            const Text('Thống kê HTTP'),
          ],
        ),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _statRow('Tổng cộng', '${stats['total']}', Icons.http),
              _statRow('Thành công', '${stats['success']}',
                  Icons.check_circle, Colors.green),
              _statRow(
                  'Lỗi', '${stats['error']}', Icons.error, Colors.red),
              _statRow('Đang chờ', '${stats['pending']}', Icons.pending,
                  Colors.orange),
              _statRow('TB Duration', '${stats['avgDuration']}ms',
                  Icons.timer, Colors.blue),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Get.back(), child: const Text('Đóng')),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, IconData icon,
      [Color? color]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color ?? Colors.grey, size: 20),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w500))),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color ?? Colors.black)),
        ],
      ),
    );
  }

  void _showClearDialog(BuildContext context) {
    Get.dialog(
      AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange[400]),
            const SizedBox(width: 8),
            const Text('Xoá tất cả log'),
          ],
        ),
        content: const Text(
            'Bạn có chắc muốn xoá tất cả HTTP log? Không thể hoàn tác.'),
        actions: [
          TextButton(
              onPressed: () => Get.back(), child: const Text('Huỷ')),
          ElevatedButton(
            onPressed: () {
              inspector.clearLogs();
              Get.back();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Xoá'),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Màn hình: Chi tiết 1 HTTP call
// =============================================================================

class HttpCallDetailScreen extends StatelessWidget {
  final HttpCall call;

  const HttpCallDetailScreen({super.key, required this.call});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${call.method} ${call.statusCode ?? 'PENDING'}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 18)),
            Text(call.endpoint,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.normal),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
        backgroundColor: call.statusColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.more_horiz,
                  color: Colors.white, size: 20),
            ),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            elevation: 8,
            offset: const Offset(0, 8),
            onSelected: (value) {
              switch (value) {
                case 'url':
                  _InspectorUtils.copyToClipboard(call.url);
                  break;
                case 'curl':
                  _InspectorUtils.copyCurl(call);
                  break;
                case 'share':
                  _InspectorUtils.shareCall(call);
                  break;
              }
            },
            itemBuilder: (_) => [
              _InspectorUtils.buildPopupItem(
                  value: 'url',
                  icon: Icons.link,
                  title: 'Copy URL',
                  subtitle: 'Copy endpoint URL',
                  color: Colors.orange),
              _InspectorUtils.buildPopupItem(
                  value: 'curl',
                  icon: Icons.terminal,
                  title: 'Copy cURL',
                  subtitle: 'Dùng cho Postman/terminal',
                  color: Colors.green),
              _InspectorUtils.buildPopupItem(
                  value: 'share',
                  icon: Icons.share,
                  title: 'Chia sẻ',
                  subtitle: 'Chia sẻ chi tiết request',
                  color: Colors.blue),
            ],
          ),
        ],
      ),
      body: DefaultTabController(
        length: 4,
        child: Column(
          children: [
            _buildStatusBar(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                children: [
                  _buildOverviewTab(),
                  _buildDataTab(
                    title: 'Request Data',
                    icon: Icons.upload_rounded,
                    color: Colors.blue,
                    data: call.requestData,
                  ),
                  _buildDataTab(
                    title: 'Response Data',
                    icon: Icons.download_rounded,
                    color: call.isSuccess ? Colors.green : Colors.red,
                    data: call.responseData,
                    isResponse: true,
                  ),
                  _buildHeadersTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: call.statusColor,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
              child: _statusItem(
                  'Duration', '${call.duration ?? 0}ms', Icons.timer)),
          Container(width: 1, height: 40, color: Colors.white30),
          Expanded(
              child: _statusItem('Size',
                  _InspectorUtils.formatSize(call.responseData), Icons.storage)),
          Container(width: 1, height: 40, color: Colors.white30),
          Expanded(
              child: _statusItem(
                  'Time',
                  _InspectorUtils.formatTime(call.requestTime),
                  Icons.access_time)),
        ],
      ),
    );
  }

  Widget _statusItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2)),
        ],
      ),
      child: TabBar(
        labelColor: call.statusColor,
        unselectedLabelColor: Colors.grey,
        indicatorColor: call.statusColor,
        indicatorWeight: 3,
        tabs: const [
          Tab(icon: Icon(Icons.info_outline), text: 'Tổng quan'),
          Tab(icon: Icon(Icons.upload), text: 'Request'),
          Tab(icon: Icon(Icons.download), text: 'Response'),
          Tab(icon: Icon(Icons.list), text: 'Headers'),
        ],
      ),
    );
  }

  // --- Tab tổng quan ---

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoCard('Thông tin Request', Icons.upload_rounded, [
            _infoRow('URL', call.url, isSelectable: true),
            _infoRow('Method', call.method),
            _infoRow('Thời gian', call.requestTime.toString()),
            if (call.requestData != null)
              _infoRow(
                  'Kích thước', _InspectorUtils.formatSize(call.requestData)),
          ]),
          const SizedBox(height: 16),
          _infoCard('Thông tin Response', Icons.download_rounded, [
            _infoRow('Status Code', '${call.statusCode ?? 'PENDING'}'),
            _infoRow('Duration', '${call.duration ?? 0}ms'),
            if (call.responseTime != null)
              _infoRow('Thời gian', call.responseTime.toString()),
            _infoRow('Kích thước',
                _InspectorUtils.formatSize(call.responseData)),
          ]),
          if (call.error != null) ...[
            const SizedBox(height: 16),
            _infoCard('Thông tin lỗi', Icons.error_outline,
                [_infoRow('Error', call.error!, isError: true)],
                isError: true),
          ],
        ],
      ),
    );
  }

  // --- Tab dữ liệu (dùng chung cho request + response) ---

  Widget _buildDataTab({
    required String title,
    required IconData icon,
    required Color color,
    required dynamic data,
    bool isResponse = false,
  }) {
    final formatted = _InspectorUtils.formatJson(data);
    final size = _InspectorUtils.formatSize(data);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: color)),
              const Spacer(),
              if (data != null)
                IconButton(
                  onPressed: () =>
                      _InspectorUtils.copyToClipboard(formatted),
                  icon: const Icon(Icons.copy, size: 20),
                  tooltip: 'Copy',
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(11),
                      topRight: Radius.circular(11),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isResponse
                            ? (call.isSuccess
                                ? Icons.check_circle
                                : Icons.error)
                            : Icons.code,
                        color: color,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isResponse
                            ? 'Response (${call.statusCode ?? 'PENDING'})'
                            : 'JSON Data',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: color),
                      ),
                      const Spacer(),
                      Text(size,
                          style: TextStyle(fontSize: 12, color: color)),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: color.withOpacity(0.2)),
                    ),
                    child: SelectableText(
                      formatted,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.4,
                        color: Colors.black87,
                      ),
                      selectionControls: _CustomTextSelectionControls(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Tab headers ---

  Widget _buildHeadersTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _headerSection('Request Headers', Icons.upload_rounded,
              call.requestHeaders, Colors.blue),
          const SizedBox(height: 20),
          _headerSection(
              'Response Headers',
              Icons.download_rounded,
              call.responseHeaders ?? {},
              call.isSuccess ? Colors.green : Colors.red),
        ],
      ),
    );
  }

  Widget _headerSection(String title, IconData icon,
      Map<String, dynamic> headers, MaterialColor color) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(11),
                topRight: Radius.circular(11),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: color.shade700, size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: color.shade700)),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${headers.length} headers',
                      style: TextStyle(
                          fontSize: 12,
                          color: color.shade700,
                          fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
          if (headers.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text('Không có headers',
                    style: TextStyle(
                        color: Colors.grey.shade500,
                        fontStyle: FontStyle.italic)),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: headers.entries.map((entry) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(entry.key,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: color.shade700,
                                      fontSize: 13)),
                              const SizedBox(height: 4),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: color.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: color.shade200, width: 0.5),
                                ),
                                child: SelectableText(
                                  entry.value.toString(),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black87,
                                      height: 1.3),
                                  selectionControls:
                                      _CustomTextSelectionControls(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              _InspectorUtils.copyToClipboard(
                                  '${entry.key}: ${entry.value}'),
                          icon: Icon(Icons.copy,
                              size: 16, color: Colors.grey.shade600),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  // --- Widget helpers ---

  Widget _infoCard(String title, IconData icon, List<Widget> children,
      {bool isError = false}) {
    final bgColor = isError ? Colors.red : Colors.grey;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bgColor.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bgColor.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(11),
                topRight: Radius.circular(11),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, color: bgColor.shade700, size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: bgColor.shade700)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value,
      {bool isSelectable = false, bool isError = false}) {
    final textColor = isError ? Colors.red.shade800 : Colors.black87;
    final labelColor = isError ? Colors.red.shade700 : Colors.grey.shade700;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text('$label:',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                    fontSize: 14)),
          ),
          Expanded(
            child: isSelectable
                ? SelectableText(value,
                    style: TextStyle(
                        fontSize: 14,
                        color: textColor,
                        fontWeight: FontWeight.w500),
                    selectionControls: _CustomTextSelectionControls())
                : Text(value,
                    style: TextStyle(
                        fontSize: 14,
                        color: textColor,
                        fontWeight: FontWeight.w500)),
          ),
          if (isSelectable)
            IconButton(
              onPressed: () => _InspectorUtils.copyToClipboard(value),
              icon: const Icon(Icons.copy, size: 16),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// Dio Interceptor — Thêm vào DioClient để tự động log
// =============================================================================

class HttpInspectorInterceptor extends dio.Interceptor {
  final HttpInspector inspector = HttpInspector.instance;

  @override
  void onRequest(
      dio.RequestOptions options, dio.RequestInterceptorHandler handler) {
    inspector.logRequest(options, data: options.data);
    super.onRequest(options, handler);
  }

  @override
  void onResponse(
      dio.Response response, dio.ResponseInterceptorHandler handler) {
    inspector.logResponse(response);
    super.onResponse(response, handler);
  }

  @override
  void onError(dio.DioException err, dio.ErrorInterceptorHandler handler) {
    inspector.logError(err);
    super.onError(err, handler);
  }
}
