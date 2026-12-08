package com.tult1803.source_base

import io.flutter.embedding.android.FlutterFragmentActivity

// Dùng FlutterFragmentActivity thay vì FlutterActivity
// Bắt buộc cho local_auth (biometric) hoạt động trên Android
class MainActivity : FlutterFragmentActivity()
