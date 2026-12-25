import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../constants/app_animations.dart';
import '../../theme/app_colors.dart';
import '../../widgets/button/custom_button.dart';
import '../../widgets/popup/custom_popup.dart';

class GlobalNetworkMonitor {
  GlobalNetworkMonitor._();

  static final instance = GlobalNetworkMonitor._();

  final _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isOffline = false;

  /// Gọi 1 lần duy nhất (App start)
  void start() {
    if (_subscription != null) return;
    _subscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivity,
    );
  }

  /// Gọi khi logout / dispose app
  void stop() {
    _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _handleConnectivity(List<ConnectivityResult> results) async {
    // Kiểm tra có adapter mạng nào khả dụng không
    final hasAdapter = !results.contains(ConnectivityResult.none);

    if (kDebugMode) {
      print('>>> Connectivity: $results, hasAdapter: $hasAdapter');
    }

    if (hasAdapter) {
      if (!_isOffline) return;

      // Có adapter nhưng cần verify internet thực sự
      final hasInternet = await _hasInternetAccess();
      if (!hasInternet) return;

      _isOffline = false;
      GlobalPopupController.instance.dismiss();
      return;
    }

    // OFFLINE — chỉ hiện popup 1 lần
    if (_isOffline) return;
    _isOffline = true;

    final context = Get.context;
    if (context == null) return;

    GlobalPopupController.instance.show(
      context: context,
      priority: PopupPriority.high,
      barrierDismissible: false,
      colorOverlay: Colors.black38,
      builder: (_) => _buildOfflineWidget(),
    );
  }

  /// Widget hiển thị khi mất kết nối
  Widget _buildOfflineWidget() {
    final isChecking = false.obs;
    return Container(
      width: Get.width,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.colorLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Lottie.asset(AppAnimations.noInternet),
          Obx(
            () => CustomButton.common(
              title: (isChecking.value ? 'connection.checking' : 'connection.check').tr,
              onTap: () async {
                isChecking.value = true;
                final connected = await checkConnectivity();
                isChecking.value = false;
                if (!connected) return;

                _isOffline = false;
                GlobalPopupController.instance.dismiss();
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Kiểm tra kết nối: adapter mạng + ping thực tế
  Future<bool> checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      if (results.contains(ConnectivityResult.none)) return false;
      return await _hasInternetAccess();
    } catch (e) {
      if (kDebugMode) print('Error checking connectivity: $e');
      return false;
    }
  }

  /// Ping DNS để xác nhận có internet thực sự
  Future<bool> _hasInternetAccess() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (e) {
      if (kDebugMode) print('No internet access: $e');
      return false;
    }
  }
}
