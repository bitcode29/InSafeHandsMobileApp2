import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/config/app_typography.dart';
import 'package:insafehands/providers/auth_provider.dart';
import 'package:provider/provider.dart';

/// Login screen matching the InSafeHands reference design.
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

  Future<void> _submit() async {
    setState(() => _usernameError = null);

    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_userNameController.text);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          duration: const Duration(seconds: 3),
          content: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1A5BB5),
                  AppColors.brandBlue,
                  Color(0xFF0F3A73),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brandBlue.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
              border: Border.all(
                color: AppColors.brandYellow.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.brandYellow.withValues(alpha: 0.95),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.handshake_rounded,
                    color: AppColors.brandBlue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Welcome to In Safe Hands',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          height: 1.2,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'You’re signed in. Let’s keep everyone safe today.',
                        style: TextStyle(
                          color: Color(0xFFE8F0FF),
                          fontWeight: FontWeight.w500,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      context.go('/home/dashboard');
    } else {
      setState(() {
        _usernameError = auth.error ?? 'User Not Found';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final size = MediaQuery.sizeOf(context);
    // Card is screen width minus horizontal padding, capped at 380.
    final cardWidth = (size.width - 44).clamp(0.0, 380.0);
    // Logo fills most of the card (Auth0App used ~250px on phone).
    final logoSize = (cardWidth * 0.72).clamp(200.0, 280.0);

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
                  vertical: 24,
                ),
                child: Container(
                  width: cardWidth,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/esh_logo-removebg-preview.png',
                          height: logoSize,
                          width: logoSize,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'IN Safe Hands',
                          textAlign: TextAlign.center,
                          style: AppTypography.pageTitleStyle(
                            color: AppColors.brandBlack,
                          ).copyWith(fontSize: AppTypography.display),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Work Safe, Go Home Safe',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyStyle(
                            color: Colors.grey.shade600,
                          ),
                        ),
                        if (_usernameError != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _usernameError!,
                            textAlign: TextAlign.center,
                            style: AppTypography.labelStyle(
                              color: AppColors.danger,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 28),
                        Container(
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
                                  Icons.person,
                                  color: AppColors.brandBlack,
                                  size: 24,
                                ),
                              ),
                              Expanded(
                                child: TextFormField(
                                  controller: _userNameController,
                                  style: const TextStyle(
                                    color: AppColors.brandBlack,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submit(),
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
                                    if (value == null ||
                                        value.trim().isEmpty) {
                                      return '';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.brandYellow,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: auth.loading ? null : _submit,
                                borderRadius: BorderRadius.circular(12),
                                splashColor: AppColors.brandYellowHover,
                                child: Center(
                                  child: auth.loading
                                      ? const SizedBox(
                                          height: 22,
                                          width: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: AppColors.brandBlack,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Login',
                                              style: AppTypography.buttonStyle(
                                                color: AppColors.brandBlack,
                                              ),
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
