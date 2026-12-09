package com.moniva.sourceBase

import io.flutter.embedding.android.FlutterFragmentActivity

// Dùng FlutterFragmentActivity thay vì FlutterActivity
// Bắt buộc cho local_auth (biometric) hoạt động trên Android
class MainActivity : FlutterFragmentActivity()
