import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final String password;
  final String name;
  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.password,
    required this.name,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  bool _isChecking = false;
  bool _canResend = false;
  int _resendCountdown = 60;
  String? _errorMessage;
  Timer? _timer;
  Timer? _checkTimer;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    // Create account and send verification email
    _initializeVerification();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _checkTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initializeVerification() async {
    final auth = Provider.of<AuthService>(context, listen: false);

    // Create account first
    final user = await auth.signUpWithEmail(
      widget.email,
      widget.password,
      widget.name,
    );

    if (user == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = auth.error ?? 'สร้างบัญชีไม่สำเร็จ';
        });
      }
      return;
    }

    // Send verification email
    final sent = await auth.sendEmailVerification();

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (!sent) {
          _errorMessage = auth.error ?? 'ส่งอีเมลไม่สำเร็จ';
        }
      });

      if (sent) {
        _startResendCooldown();
        _startAutoCheck();
      }
    }
  }

  void _startResendCooldown() {
    setState(() {
      _canResend = false;
      _resendCountdown = 60;
    });

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendCountdown--;
        if (_resendCountdown <= 0) {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  void _startAutoCheck() {
    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      // Check if email has been verified via Firebase link
      if (!mounted) {
        timer.cancel();
        return;
      }
      await _checkVerification();
    });
  }

  Future<void> _checkVerification() async {
    if (_isChecking) return;

    setState(() => _isChecking = true);

    final auth = Provider.of<AuthService>(context, listen: false);
    final isVerified = await auth.isEmailVerified();

    if (isVerified && mounted) {
      _checkTimer?.cancel();
      _timer?.cancel();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ยืนยันอีเมลสำเร็จ!'),
          backgroundColor: AppTheme.accentGreen,
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } else if (mounted) {
      setState(() => _isChecking = false);
    }
  }

  Future<void> _resendEmail() async {
    if (!_canResend) return;

    final auth = Provider.of<AuthService>(context, listen: false);
    final sent = await auth.sendEmailVerification();

    if (sent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ส่งอีเมลยืนยันอีกครั้งแล้ว'),
          backgroundColor: AppTheme.accentGreen,
        ),
      );
      _startResendCooldown();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'ส่งอีเมลไม่สำเร็จ'),
          backgroundColor: AppTheme.accentRed,
        ),
      );
    }
  }

  Future<void> _cancelAndGoBack() async {
    // Delete unverified account
    final auth = Provider.of<AuthService>(context, listen: false);
    await auth.deleteUnverifiedAccount();

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF9E5DD), Color(0xFFFCEFE9), Color(0xFFF3D5C9)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const SizedBox(height: 40),

                // Email icon with pulse animation
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.accentPink, AppTheme.accentBlue],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accentPink.withOpacity(0.3),
                              blurRadius: 30,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.mark_email_unread_rounded,
                          size: 42,
                          color: Color(0xFF014f53),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),

                // Title
                const Text(
                  'Verify Your Email',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  'เราได้ส่งลิงก์ยืนยันทางอีเมลไปที่',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textSecondary.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentPink.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.accentPink.withOpacity(0.2),
                    ),
                  ),
                  child: Text(
                    widget.email,
                    style: const TextStyle(
                      color: AppTheme.accentPink,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Loading or Content
                if (_isLoading)
                  const Column(
                    children: [
                      SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: AppTheme.accentPink,
                          strokeWidth: 2.5,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'กำลังสร้างบัญชีและส่งอีเมลลิงก์...',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      // Instructions
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.accentBlue.withOpacity(0.2),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: AppTheme.accentBlue,
                              size: 28,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'กรุณาตรวจสอบกล่องข้อความอีเมลของคุณ',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'คลิกลิงก์ที่ถูกส่งจาก Firebase เพื่อยืนยันอีเมลของคุณ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.textSecondary.withOpacity(0.8),
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Check verification button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isChecking ? null : _checkVerification,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentPink,
                            foregroundColor: AppTheme.primaryDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 8,
                            shadowColor: AppTheme.accentPink.withOpacity(0.4),
                          ),
                          child: _isChecking
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: AppTheme.primaryDark,
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      'กำลังตรวจสอบ...',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                )
                              : const Text(
                                  'ตรวจสอบอีกครั้ง (Refresh)',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Auto check text
                      Text(
                        'ระบบจะตรวจสอบการคลิกลิงก์อัตโนมัติทุก 3 วินาที',
                        style: TextStyle(
                          color: AppTheme.textMuted.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Error message
                      if (_errorMessage != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentRed.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.accentRed.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: AppTheme.accentRed,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: AppTheme.accentRed,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 24),

                      // Resend email
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'ยังไม่ได้รับอีเมลลิงก์?  ',
                            style: TextStyle(
                              color: AppTheme.textMuted.withOpacity(0.7),
                              fontSize: 14,
                            ),
                          ),
                          GestureDetector(
                            onTap: _canResend ? _resendEmail : null,
                            child: Text(
                              _canResend
                                  ? 'ส่งอีเมลอีกครั้ง'
                                  : 'ส่งอีกครั้งใน $_resendCountdown วินาที',
                              style: TextStyle(
                                color: _canResend
                                    ? AppTheme.accentPink
                                    : AppTheme.textMuted.withOpacity(0.5),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Cancel
                      TextButton(
                        onPressed: _cancelAndGoBack,
                        child: const Text(
                          'ยกเลิกการสมัครและกลับหน้าแรก',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
