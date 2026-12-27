import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/services/auth_service.dart';
import '../../../core/theme/pocket_pig_theme.dart';
import '../../../core/widgets/cozy_dialog_components.dart';

/// Cute & Cozy member authentication screen supporting Register & Login via
/// REST API, configurable Server URL, and Offline Guest Mode (SQLite).
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.authService,
    required this.onAuthenticated,
    required this.onContinueAsGuest,
  });

  final AuthService authService;
  final VoidCallback onAuthenticated;
  final VoidCallback onContinueAsGuest;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _identifierController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isRegisterMode = false;
  String? _localValidationError;

  @override
  void dispose() {
    _identifierController.dispose();
    _usernameController.dispose();
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    HapticFeedback.lightImpact();
    setState(() => _localValidationError = null);

    final password = _passwordController.text;
    if (_isRegisterMode) {
      final username = _usernameController.text.trim();
      final email = _emailController.text.trim();
      if (username.length < 3) {
        setState(() => _localValidationError = 'ชื่อผู้ใช้ต้องมีอย่างน้อย 3 ตัวอักษร');
        return;
      }
      if (!email.contains('@')) {
        setState(() => _localValidationError = 'กรุณากรอกอีเมลให้ถูกต้อง');
        return;
      }
      if (password.length < 6) {
        setState(() => _localValidationError = 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร');
        return;
      }

      final ok = await widget.authService.register(
        username: username,
        email: email,
        password: password,
        displayName: _displayNameController.text.trim(),
      );
      if (ok && mounted) {
        widget.onAuthenticated();
      }
    } else {
      final identifier = _identifierController.text.trim();
      if (identifier.isEmpty || password.isEmpty) {
        setState(() => _localValidationError = 'กรุณากรอกชื่อผู้ใช้/อีเมล และรหัสผ่าน');
        return;
      }
      final ok = await widget.authService.login(
        identifier: identifier,
        password: password,
      );
      if (ok && mounted) {
        widget.onAuthenticated();
      }
    }
  }

  Future<void> _showServerUrlDialog() async {
    final controller = TextEditingController(text: widget.authService.baseUrl);
    final savedUrl = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return CozyModalShell(
          title: 'ตั้งค่า Server API URL',
          subtitle: 'กำหนดที่อยู่เซิร์ฟเวอร์สำหรับเชื่อมต่อ API',
          headerBadge: const CozyHeaderOrb(
            emoji: '🌐',
            colors: <Color>[
              Color(0xFFD6F0FF),
              Color(0xFF7AC6FF),
              Color(0xFF3A8DDE),
            ],
          ),
          content: CozyFormSection(
            title: 'API Base URL',
            emoji: '🔗',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                CozyTextField(
                  fieldKey: const Key('server_url_input'),
                  controller: controller,
                  leadingIcon: Icons.dns_rounded,
                  hintText: 'http://10.0.2.2:3000',
                ),
                const SizedBox(height: 8),
                const Text(
                  '• Android Emulator: http://10.0.2.2:3000\n• Web / Desktop: http://localhost:3000\n• มือถือจริง: http://<IP เครื่องคอม>:3000',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          actions: Row(
            children: <Widget>[
              Expanded(
                flex: 2,
                child: CozySecondaryButton(
                  label: 'ยกเลิก',
                  onTap: () => Navigator.of(dialogContext).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: CozyPrimaryButton(
                  buttonKey: const Key('server_url_save_button'),
                  label: 'บันทึก URL',
                  onTap: () =>
                      Navigator.of(dialogContext).pop(controller.text.trim()),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (savedUrl != null && savedUrl.isNotEmpty) {
      await widget.authService.updateServerUrl(savedUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authService,
      builder: (BuildContext context, Widget? child) {
        final auth = widget.authService;
        final errorText = _localValidationError ?? auth.errorMessage;

        return Scaffold(
          backgroundColor: PocketPigColors.canvasTop,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  PocketPigColors.canvasTop,
                  PocketPigColors.canvasMid,
                  PocketPigColors.canvasBottom,
                ],
                stops: <double>[0.0, 0.52, 1.0],
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: <Widget>[
                  // Discrete Server URL settings button in top-right
                  Positioned(
                    top: 10,
                    right: 14,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.86),
                      shape: const CircleBorder(
                        side: BorderSide(
                          color: PocketPigColors.borderSoftPink,
                          width: 1.3,
                        ),
                      ),
                      child: InkWell(
                        key: const Key('auth_server_url_button'),
                        customBorder: const CircleBorder(),
                        onTap: _showServerUrlDialog,
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.dns_rounded,
                            size: 20,
                            color: PocketPigColors.pinkDeep,
                          ),
                        ),
                      ),
                    ),
                  ),

                  Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            // Brand Logo & Tagline
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 72),
                                child: Image.asset(
                                  'assets/images/pocket_pig_logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'ออมเงินกับน้องหมู 3D • ซิงก์คลาวด์ & เก็บใน SQLite',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: PocketPigColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Main Cute & Cozy Auth Card
                            Container(
                              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(32),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: <Color>[
                                    Color(0xFFFFFDFB),
                                    Color(0xFFFFF5F9),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.96),
                                  width: 2.0,
                                ),
                                boxShadow: const <BoxShadow>[
                                  BoxShadow(
                                    color: PocketPigColors.pinkShadow,
                                    blurRadius: 28,
                                    offset: Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  // Mode Toggle Pills (Login / Register)
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: CozySelectPill(
                                          pillKey: const Key('auth_tab_login'),
                                          emoji: '🔑',
                                          label: 'เข้าสู่ระบบ',
                                          selected: !_isRegisterMode,
                                          onTap: () => setState(() {
                                            _isRegisterMode = false;
                                            _localValidationError = null;
                                          }),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: CozySelectPill(
                                          pillKey: const Key('auth_tab_register'),
                                          emoji: '✨',
                                          label: 'สมัครสมาชิก',
                                          selected: _isRegisterMode,
                                          onTap: () => setState(() {
                                            _isRegisterMode = true;
                                            _localValidationError = null;
                                          }),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  if (!_isRegisterMode) ...<Widget>[
                                    CozyTextField(
                                      fieldKey: const Key('auth_identifier_input'),
                                      controller: _identifierController,
                                      leadingIcon: Icons.person_rounded,
                                      hintText: 'ชื่อผู้ใช้ หรือ อีเมล',
                                    ),
                                  ] else ...<Widget>[
                                    CozyTextField(
                                      fieldKey: const Key('auth_username_input'),
                                      controller: _usernameController,
                                      leadingIcon: Icons.alternate_email_rounded,
                                      hintText: 'ชื่อผู้ใช้ (อย่างน้อย 3 ตัวอักษร)',
                                    ),
                                    const SizedBox(height: 10),
                                    CozyTextField(
                                      fieldKey: const Key('auth_display_name_input'),
                                      controller: _displayNameController,
                                      leadingIcon: Icons.badge_rounded,
                                      hintText: 'ชื่อเล่นที่จะแสดงในแอป (ไม่บังคับ)',
                                    ),
                                    const SizedBox(height: 10),
                                    CozyTextField(
                                      fieldKey: const Key('auth_email_input'),
                                      controller: _emailController,
                                      leadingIcon: Icons.email_rounded,
                                      keyboardType: TextInputType.emailAddress,
                                      hintText: 'อีเมล เช่น piggy@example.com',
                                    ),
                                  ],
                                  const SizedBox(height: 10),

                                  // Password input
                                  _CozyPasswordField(
                                    fieldKey: const Key('auth_password_input'),
                                    controller: _passwordController,
                                    hintText: _isRegisterMode
                                        ? 'รหัสผ่าน (อย่างน้อย 6 ตัวอักษร)'
                                        : 'รหัสผ่าน',
                                    onSubmitted: (_) => _submit(),
                                  ),

                                  if (errorText != null) ...<Widget>[
                                    const SizedBox(height: 12),
                                    Container(
                                      key: const Key('auth_error_banner'),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFEEF0),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: const Color(0xFFFFB8C0),
                                        ),
                                      ),
                                      child: Text(
                                        errorText,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFFC9303A),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),

                                  CozyPrimaryButton(
                                    buttonKey: const Key('auth_submit_button'),
                                    label: auth.isLoading
                                        ? 'กำลังเชื่อมต่อ...'
                                        : (_isRegisterMode
                                            ? 'สมัครสมาชิกและเริ่มออม 🐷'
                                            : 'เข้าสู่ระบบ 🐷'),
                                    onTap: auth.isLoading ? () {} : _submit,
                                  ),
                                  const SizedBox(height: 10),

                                  CozySecondaryButton(
                                    buttonKey: const Key('auth_guest_button'),
                                    label: 'เข้าใช้งานแบบออฟไลน์ (Guest / SQLite)',
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      widget.authService.enterGuestMode();
                                      widget.onContinueAsGuest();
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Server: ${auth.baseUrl}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: PocketPigColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CozyPasswordField extends StatefulWidget {
  const _CozyPasswordField({
    required this.fieldKey,
    required this.controller,
    required this.hintText,
    this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_CozyPasswordField> createState() => _CozyPasswordFieldState();
}

class _CozyPasswordFieldState extends State<_CozyPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8FB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF6D5E5), width: 1.4),
      ),
      padding: const EdgeInsets.only(left: 10, right: 6, top: 3, bottom: 3),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Color(0xFFFFEAF3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_rounded,
              size: 17,
              color: PocketPigColors.pinkDeep,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: widget.fieldKey,
              controller: widget.controller,
              obscureText: _obscure,
              onSubmitted: widget.onSubmitted,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: PocketPigColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: PocketPigColors.textMuted,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _obscure = !_obscure),
            icon: Icon(
              _obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded,
              size: 19,
              color: PocketPigColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
