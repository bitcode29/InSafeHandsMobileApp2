import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:insafehands/screens/sign_in/azure_oauth_webview_page.dart';

/// Result of Azure AD interactive login.
class MicrosoftAuthResult {
  const MicrosoftAuthResult({
    required this.email,
    required this.accessToken,
    this.idToken,
    this.displayName,
  });

  final String email;
  final String accessToken;
  final String? idToken;
  final String? displayName;
}

/// Azure AD login using the MobileWeb SPA redirect URI inside an isolated
/// full-screen WebView (not Custom Tabs / AppAuth, not aad_oauth).
///
/// Client ID, tenant, redirect, and scopes come from [AppConfig] — do not
/// hardcode them here.
///
/// Flow: authorize (PKCE) → intercept `…/sign-in?code=` → redeem tokens via
/// JS `fetch` at the SPA origin → return email for EHS WebLogin.
class MicrosoftAuthService {
  MicrosoftAuthService();

  String? _idToken;

  /// Opens Microsoft login UI. Requires a [BuildContext] with a Navigator
  /// (SignIn screen). Uses `rootNavigator` — never GoRouter's key.
  Future<MicrosoftAuthResult> login(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final result = await navigator.push<Object?>(
      MaterialPageRoute<Object?>(
        fullscreenDialog: true,
        builder: (_) => const AzureOAuthWebViewPage(),
      ),
    );

    if (result == null) {
      throw Exception('Sign-in was cancelled.');
    }
    if (result is Exception) {
      throw result;
    }
    if (result is! MicrosoftAuthResult) {
      throw Exception('Sign-in returned an unexpected result.');
    }

    _idToken = result.idToken;
    return result;
  }

  Future<void> logout() async {
    // Interactive Azure logout needs the SPA post-logout URI in a browser;
    // clearing local OAuth state is enough for "Log Out" before Enter To System.
    _idToken = null;
    if (kDebugMode) {
      debugPrint('Microsoft local session cleared.');
    }
  }

  Future<bool> hasCachedSession() async => _idToken != null;

  static Map<String, dynamic> claimsFromJwt(String? jwt) {
    if (jwt == null || jwt.isEmpty) return {};
    try {
      final parts = jwt.split('.');
      if (parts.length < 2) return {};
      var payload = parts[1];
      final rem = payload.length % 4;
      if (rem > 0) {
        payload = payload.padRight(payload.length + (4 - rem), '=');
      }
      payload = payload.replaceAll('-', '+').replaceAll('_', '/');
      final decoded = utf8.decode(base64Decode(payload));
      final map = jsonDecode(decoded);
      if (map is Map<String, dynamic>) return map;
      if (map is Map) return Map<String, dynamic>.from(map);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('JWT decode failed: $e');
      }
    }
    return {};
  }

  static String? emailFromClaims(Map<String, dynamic> claims) {
    for (final key in const [
      'email',
      'preferred_username',
      'upn',
      'unique_name',
      'sub',
    ]) {
      final value = claims[key]?.toString().trim() ?? '';
      if (value.contains('@')) return value;
    }
    return null;
  }
}
