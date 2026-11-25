import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  final AppController ctrl;
  const LoginScreen({super.key, required this.ctrl});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isSignUp = false;
  final _idCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _idCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      if (isSignUp) {
        await widget.ctrl.signUpOwner(
          fullName: _nameCtrl.text,
          phone: _phoneCtrl.text,
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
      } else {
        await widget.ctrl.signIn(_idCtrl.text, _passCtrl.text);
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, e.toString().replaceFirst('Exception: ', ''), isError: true);
      }
    }
  }

  void _openForgotPasswordSheet() {
    final resetEmailCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.ctrl.t('forgot_password'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              widget.ctrl.lang == AppLang.hi
                  ? 'यदि आपने अपने खाते में ईमेल जोड़ा है, तो रीसेट लिंक भेजा जाएगा। अन्यथा पीजी मालिक या डेवलपर से पासवर्ड रीसेट करवाएँ।'
                  : 'If you added a recovery email to your account, a reset link will be sent. Otherwise, ask your PG Owner or Developer to reset your PIN/password.',
              style: const TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                final email = resetEmailCtrl.text.trim();
                if (!email.contains('@')) return;
                Navigator.pop(ctx);
                try {
                  await widget.ctrl.sendPasswordResetEmail(email);
                  if (mounted) showSnack(context, widget.ctrl.t('reset_sent'));
                } catch (e) {
                  if (mounted) showSnack(context, e.toString(), isError: true);
                }
              },
              child: Text(widget.ctrl.t('send_reset_link')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    return Scaffold(
      backgroundColor: AppTheme.stoneCanvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar with Now Bar & Language Switch
                  // Row(
                  //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  //   children: [
                  //     Flexible(
                  //       child: Container(
                  //         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  //         decoration: BoxDecoration(
                  //           color: Colors.white,
                  //           borderRadius: BorderRadius.circular(999),
                  //           border: Border.all(color: AppTheme.surfaceBorder),
                  //         ),
                  //         child: Row(
                  //           mainAxisSize: MainAxisSize.min,
                  //           children: [
                  //             Container(
                  //               width: 7,
                  //               height: 7,
                  //               decoration: BoxDecoration(
                  //                 color: c.brand.primaryColor,
                  //                 shape: BoxShape.circle,
                  //               ),
                  //             ),
                  //             const SizedBox(width: 6),
                  //             const Flexible(
                  //               child: Text(
                  //                 'PG OS · LIVE',
                  //                 overflow: TextOverflow.ellipsis,
                  //                 style: TextStyle(color: AppTheme.textPrimary, fontSize: 11, fontWeight: FontWeight.w600),
                  //               ),
                  //             ),
                  //           ],
                  //         ),
                  //       ),
                  //     ),
                  //     const SizedBox(width: 8),
                  //     TextButton(
                  //       onPressed: c.toggleLanguage,
                  //       child: Container(
                  //         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  //         decoration: BoxDecoration(
                  //           color: Colors.white,
                  //           borderRadius: BorderRadius.circular(999),
                  //           border: Border.all(color: AppTheme.surfaceBorder),
                  //         ),
                  //         child: Text(
                  //           c.lang == AppLang.en ? 'हिंदी में बदलें' : 'English',
                  //           style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 12),
                  //         ),
                  //       ),
                  //     ),
                  //   ],
                  // ),
                  const SizedBox(height: 16),

                  // Daylight Enterprise Brand Hero Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.obsidianMetalCard(c.brand.primaryColor),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/brand/app_icon.png',
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: c.brand.primaryColor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                c.brand.appName.isNotEmpty ? c.brand.appName[0].toUpperCase() : 'N',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 22),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.brand.appName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c.t('app_tagline'),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (!c.brand.isSupabaseConfigured)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.warningBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.warningBorder),
                      ),
                      child: const Text(
                        'Supabase keys not configured yet. Update app/whitelabel/clients/nivanta_pilot.json with SUPABASE_URL & SUPABASE_ANON_KEY and run with --dart-define-from-file.',
                        style: TextStyle(color: Color(0xFF92400E), fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),

                  // Squircle Auth Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<bool>(
                            segments: [
                              ButtonSegment(value: false, label: Text(c.t('sign_in'))),
                              ButtonSegment(value: true, label: Text(c.t('create_owner_account'))),
                            ],
                            selected: {isSignUp},
                            onSelectionChanged: (v) => setState(() => isSignUp = v.first),
                          ),
                          const SizedBox(height: 18),
                          if (isSignUp) ...[
                            TextField(
                              controller: _nameCtrl,
                              decoration: InputDecoration(labelText: c.t('full_name')),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(labelText: c.t('phone_10')),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(labelText: c.t('email_optional')),
                            ),
                          ] else ...[
                            TextField(
                              controller: _idCtrl,
                              decoration: InputDecoration(labelText: c.t('phone_or_email')),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passCtrl,
                            obscureText: true,
                            decoration: InputDecoration(labelText: c.t('password')),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            onPressed: (!c.brand.isSupabaseConfigured || c.busy) ? null : _submit,
                            child: c.busy
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : Text('${isSignUp ? c.t('create_owner_account') : c.t('sign_in')} →'),
                          ),
                          if (!isSignUp)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _openForgotPasswordSheet,
                                child: Text(
                                  c.t('forgot_password'),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                ),
                              ),
                            ),
                          if (!isSignUp)
                            Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.daylightCanvas,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.surfaceBorder),
                              ),
                              child: const Text(
                                'Caretakers & Tenants: Use "Sign In" with your 10-digit mobile number and PIN shared by your PG.',
                                style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, height: 1.35),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
