import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../routes/app_routes.dart';
import '../services/api_service.dart';

class AuthController extends GetxController {
  AuthController({required this.api});

  final ApiService api;

  static const _keyToken = 'auth_token';
  static const _keyUser = 'auth_user';

  final isLoggedIn = false.obs;
  final isLoading = false.obs;
  final currentUser = Rxn<UserModel>();

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_keyToken);
    final userJson = prefs.getString(_keyUser);

    if (token != null && token.isNotEmpty && userJson != null) {
      api.setToken(token);
      currentUser.value = UserModel.fromJson(
        jsonDecode(userJson) as Map<String, dynamic>,
      );
      isLoggedIn.value = true;
    }
  }

  Future<void> login(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      Get.snackbar(
        'Validasi',
        'Email dan password wajib diisi',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;
    try {
      final res = await api.post(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      final data = res['data'] as Map<String, dynamic>;
      await _saveSession(
        data['token'] as String,
        UserModel.fromJson(data['user'] as Map<String, dynamic>),
      );
      Get.offAllNamed(AppRoutes.home);
    } catch (e) {
      Get.snackbar(
        'Login Gagal',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? nim,
    String? phone,
  }) async {
    if (name.trim().isEmpty || email.trim().isEmpty || password.length < 6) {
      Get.snackbar(
        'Validasi',
        'Lengkapi nama, email, dan password minimal 6 karakter',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      return;
    }

    isLoading.value = true;
    try {
      final res = await api.post(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          if (nim != null && nim.trim().isNotEmpty) 'nim': nim.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        },
      );
      final data = res['data'] as Map<String, dynamic>;
      await _saveSession(
        data['token'] as String,
        UserModel.fromJson(data['user'] as Map<String, dynamic>),
      );
      Get.offAllNamed(AppRoutes.home);
    } catch (e) {
      Get.snackbar(
        'Registrasi Gagal',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUser);
    api.setToken(null);
    currentUser.value = null;
    isLoggedIn.value = false;
    Get.offAllNamed(AppRoutes.login);
  }

  Future<void> _saveSession(String token, UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
    await prefs.setString(_keyUser, jsonEncode(user.toJson()));
    api.setToken(token);
    currentUser.value = user;
    isLoggedIn.value = true;
  }
}
