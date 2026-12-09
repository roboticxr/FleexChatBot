import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'chat_service.dart';

class ConnectionService {
  static Future<bool> checkReachable() async {
    try {
      await ChatApi.getCategories().timeout(const Duration(seconds: 5));
      return true;
    } catch (_) {
      return false;
    }
  }
}