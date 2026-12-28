import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  UserModel? _user;
  bool _initializing = true;
  bool _isLoading = false;
  String? _error;
  StreamSubscription<UserModel?>? _userSub;

  UserModel? get user => _user;
  bool get initializing => _initializing;
  bool get isLoading => _isLoading;
  String? get error => _error;

  AuthProvider() {
    _restoreSession();
  }

  // Runs once when the app starts: if a user is already signed in, load their data
  Future<void> _restoreSession() async {
    try {
      final current = _service.currentUser;
      if (current != null) {
        final model = await _service
            .getUser(current.uid)
            .timeout(const Duration(seconds: 5));
        if (model != null && model.isActive) {
          _bind(model);
        } else {
          await _service.logout();
        }
      }
    } catch (e) {
      debugPrint('Restore session error: $e');
      try {
        await _service.logout();
      } catch (_) {}
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) {
    return _run(() async {
      _bind(await _service.login(email: email, password: password));
    });
  }

  Future<bool> register({
    required String username,
    required String email,
    required String phone,
    required String password,
  }) {
    return _run(() async {
      _bind(
        await _service.register(
          username: username,
          email: email,
          phone: phone,
          password: password,
        ),
      );
    });
  }

  Future<void> logout() async {
    await _userSub?.cancel();
    _userSub = null;
    await _service.logout();
    _user = null;
    notifyListeners();
  }

  void _bind(UserModel model) {
    _user = model;
    _userSub?.cancel();
    _userSub = _service.watchUser(model.uid).listen(
      (fresh) async {
        if (fresh == null || !fresh.isActive) {
          await logout();
          return;
        }
        _user = fresh;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('watchUser stream error: $e');
      },
    );
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  // Shared helper: handles loading state and errors for login/register
  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await action();
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Operation failed. Please try again';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }
}
