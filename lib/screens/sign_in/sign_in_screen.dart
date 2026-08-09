import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/api_environment.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:insafehands/widgets/app_snack.dart';
import 'package:provider/provider.dart';

/// Login screen matching Auth0App:
/// 1) LogIn → Microsoft OAuth
/// 2) Enter To System → EHS WebLogin → dashboard
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userNameController = TextEditingController();
  String? _usernameError;

  @override
  void dispose() {
    _userNameController.dispose();
    super.dispose();
  }

  Future<void> _onPrimaryAction() async {
    setState(() => _usernameError = null);
    final auth = context.read<AuthProvider>();

    if (auth.useMicrosoftOAuth) {
      if (!auth.oauthSignedIn) {
        final ok = await auth.signInWithMicrosoft(context);
        if (!mounted) return;
        if (!ok) {
          setState(() {
            _usernameError = auth.error ?? 'Microsoft sign-in failed';
          });
        }
        return;
      }

      final ok = await auth.enterToSystem();
      if (!mounted) return;
      if (ok) {
        AppSnack.success(
          context,
          'You’re signed in. Let’s keep everyone safe today.',
          title: 'Welcome to In Safe Hands',
        );
        context.go('/home/dashboard');
      } else {
        setState(() {
          _usernameError = auth.error ?? 'User Not Found';
        });
      }
      return;
    }

    await _submitUsernameLogin();
  }

  Future<void> _submitUsernameLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_userNameController.text);
    if (!mounted) return;

    if (ok) {
      AppSnack.success(
        context,
        'You’re signed in. Let’s keep everyone safe today.',
        title: 'Welcome to In Safe Hands',
      );
      context.go('/home/dashboard');
    } else {
      setState(() {
        _usernameError = auth.error ?? 'User Not Found';
      });
    }
  }

  Future<void> _onMicrosoftLogout() async {
    setState(() => _usernameError = null);
    await context.read<AuthProvider>().clearMicrosoftSession();
  }

  /// Hidden gesture: 5s hold on LogIn / Enter To System toggles prod ↔ dev.
  Future<void> _onApiEnvironmentHold() async {
    final auth = context.read<AuthProvider>();
    final env = context.read<ApiEnvironment>();
    final useProduction = !env.useProductionApi;

    setState(() => _usernameError = null);
    // Mid-flow OAuth / Enter To System must re-start against the new API.
    if (auth.oauthSignedIn) {
      await auth.clearMicrosoftSession();
    }
    await env.setUseProductionApi(useProduction);
    if (!mounted) return;

    if (useProduction) {
      AppSnack.success(
        context,
        'Using production API.',
        title: 'API: Production',
      );
    } else {
      AppSnack.success(
        context,
        env.apiUrl,
        title: 'API: Development',
        duration: const Duration(seconds: 4),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final size = MediaQuery.sizeOf(context);
    final cardWidth = (size.width - 44).clamp(0.0, 380.0);
    final logoMarkSize = (cardWidth * 0.30).clamp(96.0, 118.0);
    final oauthMode = auth.useMicrosoftOAuth;
    final oauthReady = auth.oauthSignedIn;
    final buttonLabel = oauthMode
        ? (oauthReady ? 'Enter To System' : 'LogIn')
        : 'Login';
    final buttonIcon = oauthMode
        ? (oauthReady
            ? Icons.dashboard_customize_outlined
            : Icons.verified_user_outlined)
        : Icons.login_rounded;

    return Scaffold(
      backgroundColor: AppColors.brandYellow,
      body: Stack(
        children: [
          const Positioned.fill(child: _LoginBackgroundDecor()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 16,
                ),
                child: Container(
                  width: cardWidth,
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFFFFF1A8),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7A6500).withValues(alpha: 0.16),
                        blurRadius: 34,
                        offset: const Offset(0, 16),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _BrandMark(size: logoMarkSize),
                        const SizedBox(height: 10),
                        Text(
                          'IN Safe Hands',
                          textAlign: TextAlign.center,
                          style: AppTypography.pageTitleStyle(
                            color: AppColors.brandBlue,
                          ).copyWith(
                            fontSize: AppTypography.display,
                            letterSpacing: -0.4,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Work Safe, Go Home Safe',
                          textAlign: TextAlign.center,
                          style: AppTypography.subHeaderStyle(
                            color: AppColors.brandBlue.withValues(alpha: 0.78),
                          ).copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.15,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const _BrandRule(),
                        if (_usernameError != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.danger,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _usernameError!,
                                  style: AppTypography.labelStyle(
                                    color: AppColors.danger,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (oauthMode && oauthReady) ...[
                          const SizedBox(height: 12),
                          _SignedInBanner(
                            displayName: auth.oauthDisplayName,
                            email: auth.oauthEmail,
                          ),
                        ],
                        if (!oauthMode) ...[
                          const SizedBox(height: 14),
                          _UsernameField(
                            controller: _userNameController,
                            onSubmitted: (_) => _onPrimaryAction(),
                          ),
                        ],
                        const SizedBox(height: 14),
                        _PrimaryCta(
                          label: buttonLabel,
                          icon: buttonIcon,
                          loading: auth.loading,
                          onTap: auth.loading ? null : _onPrimaryAction,
                          onEnvHoldComplete:
                              auth.loading ? null : _onApiEnvironmentHold,
                        ),
                        if (oauthMode && oauthReady) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  height: 1,
                                  color: AppColors.brandBlue.withValues(
                                    alpha: 0.14,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Text(
                                  'OR',
                                  style: AppTypography.captionStyle(
                                    color: AppColors.brandBlue.withValues(
                                      alpha: 0.55,
                                    ),
                                  ).copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  height: 1,
                                  color: AppColors.brandBlue.withValues(
                                    alpha: 0.14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed:
                                auth.loading ? null : _onMicrosoftLogout,
                            style: TextButton.styleFrom(
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              foregroundColor: AppColors.brandBlue,
                            ),
                            icon: const Icon(
                              Icons.logout_rounded,
                              size: 18,
                            ),
                            label: Text(
                              'Log Out',
                              style: AppTypography.labelStyle(
                                color: AppColors.brandBlue,
                                weight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cropped logo mark (icon only) with soft brand glow — no baked-in caption.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 12,
      height: size + 12,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.softYellow,
            AppColors.softYellow.withValues(alpha: 0.2),
            Colors.transparent,
          ],
          stops: const [0.4, 0.7, 1],
        ),
      ),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFE98A), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8A7400).withValues(alpha: 0.16),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        // Zoom into the icon mark; exclude PNG caption + transparent padding.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18.5),
          child: Transform.scale(
            scale: 2.35,
            alignment: const Alignment(0, -0.42),
            child: Image.asset(
              'assets/images/esh_logo-removebg-preview.png',
              fit: BoxFit.cover,
              width: size,
              height: size,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandRule extends StatelessWidget {
  const _BrandRule();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          gradient: const LinearGradient(
            colors: [
              Color(0x00FEE236),
              AppColors.brandYellow,
              Color(0x00FEE236),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignedInBanner extends StatelessWidget {
  const _SignedInBanner({
    required this.displayName,
    required this.email,
  });

  final String? displayName;
  final String? email;

  @override
  Widget build(BuildContext context) {
    final name = displayName?.trim();
    final hasName = name != null && name.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.softYellow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.brandYellow.withValues(alpha: 0.85),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.brandYellow,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8A7400).withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.brandBlue,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasName ? 'Signed in as $name' : 'Signed in',
                  style: AppTypography.labelStyle(
                    color: AppColors.brandBlue,
                    weight: FontWeight.w800,
                  ).copyWith(fontSize: 13.5, height: 1.25),
                ),
                if (email != null && email!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    email!,
                    style: AppTypography.captionStyle(
                      color: AppColors.brandBlue.withValues(alpha: 0.75),
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UsernameField extends StatelessWidget {
  const _UsernameField({
    required this.controller,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE8D98A),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.brandYellow,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(11),
                bottomLeft: Radius.circular(11),
              ),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.brandBlack,
              size: 24,
            ),
          ),
          Expanded(
            child: TextFormField(
              controller: controller,
              style: const TextStyle(
                color: AppColors.brandBlack,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: onSubmitted,
              decoration: InputDecoration(
                hintText: 'User Name',
                hintStyle: TextStyle(
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                  fontSize: 15,
                ),
                filled: true,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                errorStyle: const TextStyle(height: 0),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return '';
                }
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Primary CTA. Short tap runs [onTap]; a continuous 5s hold runs
/// [onEnvHoldComplete] (hidden API env switch) without firing tap.
class _PrimaryCta extends StatefulWidget {
  const _PrimaryCta({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onTap,
    this.onEnvHoldComplete,
  });

  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback? onTap;
  final VoidCallback? onEnvHoldComplete;

  @override
  State<_PrimaryCta> createState() => _PrimaryCtaState();
}

class _PrimaryCtaState extends State<_PrimaryCta> {
  static const _holdDuration = Duration(seconds: 5);

  Timer? _holdTimer;
  bool _holdCompleted = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _startHold() {
    if (widget.loading || widget.onEnvHoldComplete == null) return;
    _holdCompleted = false;
    _holdTimer?.cancel();
    _holdTimer = Timer(_holdDuration, () {
      _holdCompleted = true;
      HapticFeedback.lightImpact();
      widget.onEnvHoldComplete?.call();
    });
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _handleTap() {
    if (_holdCompleted) {
      _holdCompleted = false;
      return;
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.loading && widget.onTap != null;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.brandYellowHover,
              AppColors.brandYellow,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8A7400).withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: enabled ? (_) => _startHold() : null,
          onPointerUp: (_) => _cancelHold(),
          onPointerCancel: (_) => _cancelHold(),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? _handleTap : null,
              borderRadius: BorderRadius.circular(14),
              splashColor: Colors.white.withValues(alpha: 0.28),
              highlightColor:
                  AppColors.brandYellowHover.withValues(alpha: 0.4),
              child: Center(
                child: widget.loading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.brandBlack,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            widget.icon,
                            size: 20,
                            color: AppColors.brandBlack,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            widget.label,
                            style: AppTypography.buttonStyle(
                              color: AppColors.brandBlack,
                            ).copyWith(letterSpacing: 0.2),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 20,
                            color: AppColors.brandBlack,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft blobs + dot grids matching the reference login background.
class _LoginBackgroundDecor extends StatelessWidget {
  const _LoginBackgroundDecor();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LoginBackgroundPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _LoginBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blobPaint = Paint()
      ..color = const Color(0xFFFFE96A).withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.18),
      size.width * 0.42,
      blobPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.95, size.height * 0.72),
      size.width * 0.48,
      blobPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.55, size.height * 0.08),
      size.width * 0.22,
      blobPaint,
    );

    final dotPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    _drawDotGrid(
      canvas,
      origin: Offset(size.width * 0.62, size.height * 0.06),
      columns: 5,
      rows: 5,
      spacing: 14,
      radius: 2.2,
      paint: dotPaint,
    );
    _drawDotGrid(
      canvas,
      origin: Offset(size.width * 0.08, size.height * 0.78),
      columns: 5,
      rows: 5,
      spacing: 14,
      radius: 2.2,
      paint: dotPaint,
    );
  }

  void _drawDotGrid(
    Canvas canvas, {
    required Offset origin,
    required int columns,
    required int rows,
    required double spacing,
    required double radius,
    required Paint paint,
  }) {
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < columns; col++) {
        canvas.drawCircle(
          Offset(origin.dx + col * spacing, origin.dy + row * spacing),
          radius,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
