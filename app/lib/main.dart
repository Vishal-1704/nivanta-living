import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app_controller.dart';
import 'core/brand_config.dart';
import 'core/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/owner_setup_wizard.dart';
import 'screens/caretaker/caretaker_shell.dart';
import 'screens/owner/owner_shell.dart';
import 'screens/tenant/tenant_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final baseBrand = BrandConfig.fromEnv();
  if (baseBrand.isSupabaseConfigured) {
    await Supabase.initialize(
      url: baseBrand.supabaseUrl,
      publishableKey: baseBrand.supabaseAnonKey,
    );
  }
  final controller = AppController(baseBrand);
  await controller.init();
  runApp(NivantaApp(ctrl: controller));
}

class NivantaApp extends StatelessWidget {
  final AppController ctrl;
  const NivantaApp({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        Widget home;
        if (ctrl.currentUser == null || !ctrl.brand.isSupabaseConfigured) {
          home = LoginScreen(ctrl: ctrl);
        } else if (ctrl.needsOrgSetup) {
          home = OwnerSetupWizard(ctrl: ctrl);
        } else if (ctrl.role == 'owner') {
          home = OwnerShell(ctrl: ctrl);
        } else if (ctrl.role == 'caretaker') {
          home = CaretakerShell(ctrl: ctrl);
        } else {
          home = TenantShell(ctrl: ctrl);
        }

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: ctrl.brand.appName,
          theme: AppTheme.build(ctrl.brand.primaryColor, ctrl.brand.accentColor),
          home: home,
        );
      },
    );
  }
}
