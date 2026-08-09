import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:insafehands/config/app_config.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/services/microsoft_auth_service.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Full-screen Azure AD login WebView owned by the SignIn navigator stack.
///
/// Does **not** use GoRouter / shared navigatorKey (avoids prior aad_oauth
/// dispose crashes). Intercepts the registered SPA redirect URI when Azure
/// returns `?code=...`, then redeems the code via `fetch` from that origin
/// so SPA CORS rules are satisfied (AADSTS9002326 if redeemed from Dart HTTP).
class AzureOAuthWebViewPage extends StatefulWidget {
  const AzureOAuthWebViewPage({super.key});

  @override
  State<AzureOAuthWebViewPage> createState() => _AzureOAuthWebViewPageState();
}

class _AzureOAuthWebViewPageState extends State<AzureOAuthWebViewPage> {
  late final WebViewController _controller;
  late final String _codeVerifier;
  late final String _state;
  late final String _authorizeUrl;

  var _busy = true;
  var _handledRedirect = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _codeVerifier = _Pkce.newVerifier();
    _state = _Pkce.newState();
    _authorizeUrl = _buildAuthorizeUrl(
      codeChallenge: _Pkce.challengeS256(_codeVerifier),
      state: _state,
    );

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'AzureOAuth',
        onMessageReceived: _onJsMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _busy = true);
          },
          onPageFinished: (_) {
            if (mounted && !_handledRedirect) {
              setState(() => _busy = false);
            }
          },
          onWebResourceError: (error) {
            if (kDebugMode) {
              debugPrint('Azure WebView error: ${error.description}');
            }
          },
          onNavigationRequest: _onNavigationRequest,
          onUrlChange: (change) {
            final url = change.url;
            if (url != null) {
              unawaited(_maybeHandleRedirect(url));
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(_authorizeUrl));
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final url = request.url;
    if (_isOurRedirect(url)) {
      unawaited(_maybeHandleRedirect(url));
      // Prevent Angular SPA from consuming the auth code.
      return NavigationDecision.prevent;
    }
    return NavigationDecision.navigate;
  }

  bool _isOurRedirect(String url) {
    return url.startsWith(AppConfig.microsoftRedirectUri);
  }

  Future<void> _maybeHandleRedirect(String url) async {
    if (_handledRedirect || !_isOurRedirect(url)) return;

    final uri = Uri.parse(url);
    final error = uri.queryParameters['error'] ??
        _fragmentParams(uri)['error'];
    if (error != null && error.isNotEmpty) {
      _handledRedirect = true;
      final desc = uri.queryParameters['error_description'] ??
          _fragmentParams(uri)['error_description'] ??
          error;
      if (!mounted) return;
      Navigator.of(context).pop<Object>(
        Exception(Uri.decodeQueryComponent(desc.replaceAll('+', ' '))),
      );
      return;
    }

    final code = uri.queryParameters['code'] ?? _fragmentParams(uri)['code'];
    if (code == null || code.isEmpty) return;

    final returnedState =
        uri.queryParameters['state'] ?? _fragmentParams(uri)['state'];
    if (returnedState != null &&
        returnedState.isNotEmpty &&
        returnedState != _state) {
      _handledRedirect = true;
      if (!mounted) return;
      Navigator.of(context).pop<Object>(
        Exception('Sign-in failed: OAuth state mismatch.'),
      );
      return;
    }

    _handledRedirect = true;
    if (mounted) {
      setState(() {
        _busy = true;
        _status = 'Completing Microsoft sign-in…';
      });
    }

    await _redeemCodeViaSpaOrigin(code);
  }

  /// Redeem auth code with `fetch` while document origin is the SPA host.
  Future<void> _redeemCodeViaSpaOrigin(String code) async {
    final html = '''
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"><title>Signing in…</title></head>
<body style="font-family:sans-serif;padding:24px;color:#333">
  <p>Completing Microsoft sign-in…</p>
  <script>
    (async function () {
      function fail(msg) {
        AzureOAuth.postMessage(JSON.stringify({ ok: false, error: String(msg) }));
      }
      try {
        const body = new URLSearchParams({
          client_id: ${jsonEncode(AppConfig.microsoftClientId)},
          grant_type: 'authorization_code',
          code: ${jsonEncode(code)},
          redirect_uri: ${jsonEncode(AppConfig.microsoftRedirectUri)},
          code_verifier: ${jsonEncode(_codeVerifier)},
          scope: ${jsonEncode(AppConfig.microsoftScopes.join(' '))},
        });
        const res = await fetch(${jsonEncode(AppConfig.microsoftTokenUrl)}, {
          method: 'POST',
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
          body: body.toString(),
        });
        const text = await res.text();
        let json;
        try { json = JSON.parse(text); } catch (_) {
          fail('Token response was not JSON (HTTP ' + res.status + ')');
          return;
        }
        if (!res.ok) {
          fail(json.error_description || json.error || ('HTTP ' + res.status));
          return;
        }
        AzureOAuth.postMessage(JSON.stringify({ ok: true, tokens: json }));
      } catch (e) {
        fail(e && e.message ? e.message : e);
      }
    })();
  </script>
</body>
</html>
''';

    await _controller.loadHtmlString(
      html,
      baseUrl: AppConfig.microsoftRedirectUri,
    );
  }

  void _onJsMessage(JavaScriptMessage message) {
    try {
      final map = jsonDecode(message.message);
      if (map is! Map) {
        _popError('Unexpected token response.');
        return;
      }
      final data = Map<String, dynamic>.from(map);
      if (data['ok'] != true) {
        _popError(data['error']?.toString() ?? 'Token exchange failed.');
        return;
      }
      final tokens = data['tokens'];
      if (tokens is! Map) {
        _popError('Token response missing body.');
        return;
      }
      final tokenMap = Map<String, dynamic>.from(tokens);
      final accessToken = tokenMap['access_token']?.toString() ?? '';
      final idToken = tokenMap['id_token']?.toString();
      if (accessToken.isEmpty) {
        _popError('Login succeeded but no access token was returned.');
        return;
      }

      final claims = MicrosoftAuthService.claimsFromJwt(idToken);
      final email = MicrosoftAuthService.emailFromClaims(claims);
      final displayName = claims['name']?.toString() ??
          claims['preferred_username']?.toString();

      if (email == null || email.trim().isEmpty) {
        _popError(
          'Account email was not found in the Microsoft token. '
          'Ensure openid / profile / email scopes are granted.',
        );
        return;
      }

      if (!mounted) return;
      Navigator.of(context).pop(
        MicrosoftAuthResult(
          email: email.trim(),
          accessToken: accessToken,
          idToken: idToken,
          displayName: displayName,
        ),
      );
    } catch (e) {
      _popError(e.toString());
    }
  }

  void _popError(String message) {
    if (!mounted) return;
    Navigator.of(context).pop<Object>(Exception(message));
  }

  static Map<String, String> _fragmentParams(Uri uri) {
    final frag = uri.fragment;
    if (frag.isEmpty) return {};
    return Uri.splitQueryString(frag);
  }

  static String _buildAuthorizeUrl({
    required String codeChallenge,
    required String state,
  }) {
    final params = <String, String>{
      'client_id': AppConfig.microsoftClientId,
      'response_type': 'code',
      'redirect_uri': AppConfig.microsoftRedirectUri,
      'response_mode': 'query',
      'scope': AppConfig.microsoftScopes.join(' '),
      'state': state,
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
      'prompt': 'select_account',
    };
    return Uri.parse(AppConfig.microsoftAuthorizeUrl)
        .replace(queryParameters: params)
        .toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.brandYellow,
        foregroundColor: AppColors.brandBlack,
        title: const Text('Microsoft sign-in'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_busy)
            ColoredBox(
              color: Colors.white.withValues(alpha: 0.92),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: AppColors.brandBlack,
                    ),
                    if (_status != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _status!,
                        style: const TextStyle(
                          color: AppColors.brandBlack,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pkce {
  static final _random = Random.secure();

  static String newVerifier() {
    final bytes = List<int>.generate(64, (_) => _random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String newState() {
    final bytes = List<int>.generate(24, (_) => _random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String challengeS256(String verifier) {
    final digest = sha256.convert(utf8.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }
}
