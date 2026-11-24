import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';

class ProfileScreen extends StatefulWidget {
  final AppController ctrl;
  const ProfileScreen({super.key, required this.ctrl});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final primary = c.brand.primaryColor;
    final userPhone = c.userPhone.isNotEmpty ? c.userPhone : (c.userRecoveryEmail.isNotEmpty ? c.userRecoveryEmail : 'PG Manager');
    final orgName = c.org?.name ?? c.brand.appName;
    final isHindi = c.lang == AppLang.hi;
    final isOwner = c.role == 'owner';

    return Scaffold(
      backgroundColor: AppTheme.daylightCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // User Header Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.surfaceBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x060F172A),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: primary.withValues(alpha: 0.12),
                    child: Text(
                      userPhone.isNotEmpty ? userPhone.substring(0, 1).toUpperCase() : 'U',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userPhone,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          orgName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: AppTheme.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isOwner ? 'Owner / Admin' : 'Caretaker',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 1: Workspace & Language
            _buildSectionHeader('WORKSPACE & PREFERENCES'),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.surfaceBorder),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.language_rounded, color: primary),
                    title: Text(
                      c.t('app_language'),
                      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                    ),
                    subtitle: Text(
                      isHindi ? 'हिंदी (Devanagari) सक्रिय है' : 'English is active',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    trailing: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        side: BorderSide(color: primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => c.toggleLanguage(),
                      child: Text(
                        isHindi ? 'Switch to English' : 'हिंदी में बदलें',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: primary),
                      ),
                    ),
                  ),
                  if (isOwner) ...[
                    const Divider(height: 1, color: AppTheme.surfaceBorder),
                    SwitchListTile(
                      secondary: Icon(Icons.engineering_rounded, color: primary),
                      title: Text(
                        c.t('ground_ops_toggle'),
                        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                      subtitle: Text(
                        c.t('ground_ops_subtitle'),
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      value: c.ownerGroundOpsMode,
                      activeThumbColor: primary,
                      onChanged: (val) => c.setOwnerGroundOps(val),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Section 2: White-Label Brand & UPI Settings
            if (isOwner) ...[
              _buildSectionHeader('BRAND & PAYMENT SETTINGS'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.surfaceBorder),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.qr_code_2_rounded, color: primary),
                      title: Text(
                        c.t('qr_and_upi_setup'),
                        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                      subtitle: Text(
                        c.org?.ownerUpiId.isNotEmpty == true ? c.org!.ownerUpiId : 'No UPI ID set yet',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                      onTap: () => _showUpiSettingsDialog(context),
                    ),
                    const Divider(height: 1, color: AppTheme.surfaceBorder),
                    ListTile(
                      leading: Icon(Icons.calendar_today_rounded, color: primary),
                      title: Text(
                        c.t('billing_cycle_settings'),
                        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                      subtitle: const Text(
                        '1st-to-1st with Pro-rata first month',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Billing cycle is set to 1st-to-1st standard')),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Section 3: Staff & Caretakers
              _buildSectionHeader('STAFF & TEAM ACCESS'),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.surfaceBorder),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.badge_rounded, color: primary),
                      title: Text(
                        c.t('team_and_staff'),
                        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${c.members.where((m) => m.role == 'caretaker').length} Active Caretakers',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: TextButton.icon(
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Staff', style: TextStyle(fontSize: 12)),
                        onPressed: () => _showAddStaffDialog(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Section 4: Security & Session
            _buildSectionHeader('SECURITY & SESSION'),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.surfaceBorder),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_outline_rounded, color: AppTheme.textSecondary),
                    title: Text(
                      c.t('change_password'),
                      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                    onTap: () => _showChangePasswordDialog(context),
                  ),
                  const Divider(height: 1, color: AppTheme.surfaceBorder),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: AppTheme.danger),
                    title: Text(
                      c.t('logout'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppTheme.danger,
                      ),
                    ),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(c.t('logout')),
                          content: const Text('Are you sure you want to sign out from this device?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(c.t('cancel')),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(c.t('logout')),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await c.signOut();
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Footer Version
            Center(
              child: Text(
                'Nivanta Living Operations Platform · v2.2.0+1\nConnected to Supabase · Client: ${c.brand.appName}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, height: 1.4),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.textSecondary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _showUpiSettingsDialog(BuildContext context) {
    final c = widget.ctrl;
    final upiCtrl = TextEditingController(text: c.org?.ownerUpiId ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('UPI Payment Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your official UPI VPA (e.g. name@icici) to receive direct rent payments with 0% gateway fee.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: upiCtrl,
              decoration: const InputDecoration(
                labelText: 'Owner UPI ID (VPA)',
                hintText: 'e.g. pgowner@upi',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final val = upiCtrl.text.trim();
              if (val.isNotEmpty && c.org != null) {
                await c.updateOrgBranding(
                  name: c.org!.name,
                  upiId: val,
                  primaryHex: c.org!.primaryColor,
                  noticeDays: c.org!.defaultNoticeDays,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save UPI ID'),
          ),
        ],
      ),
    );
  }

  void _showAddStaffDialog(BuildContext context) {
    final c = widget.ctrl;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final pinCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Invite Caretaker', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Staff Name', hintText: 'e.g. Radhe Shyam'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: '10-Digit Mobile Number', hintText: '9811223344'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Initial Login PIN', hintText: 'e.g. 482910'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              final pin = pinCtrl.text.trim();
              if (name.isNotEmpty && phone.isNotEmpty && pin.isNotEmpty) {
                await c.manageTeamMember(
                  action: 'create',
                  fullName: name,
                  phone: phone,
                  password: pin,
                  memberRole: 'caretaker',
                  assignedPropertyId: c.properties.isNotEmpty ? c.properties.first.id : null,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Create Staff Login'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final c = widget.ctrl;
    final passCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password / PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final pass = passCtrl.text.trim();
              if (pass.isNotEmpty) {
                await c.changeOwnPassword(pass);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }
}
