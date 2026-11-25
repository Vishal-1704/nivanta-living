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
import 'widgets/common_widgets.dart';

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

class NivantaApp extends StatefulWidget {
  final AppController ctrl;
  const NivantaApp({super.key, required this.ctrl});

  @override
  State<NivantaApp> createState() => _NivantaAppState();
}

class _NivantaAppState extends State<NivantaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.ctrl.onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        Widget home;
        final isLoggedIn = ctrl.currentUser != null || ctrl.hasCachedSession;
        if (!isLoggedIn || !ctrl.brand.isSupabaseConfigured) {
          home = LoginScreen(ctrl: ctrl);
        } else if (ctrl.needsOrgSetup) {
          home = OwnerSetupWizard(ctrl: ctrl);
        } else if (!ctrl.hasLoadedWorkspaceOnce) {
          // Zomato-style skeleton while cold-booting offline or awaiting first server sync
          home = Scaffold(
            backgroundColor: AppTheme.daylightCanvas,
            body: OfflineSkeletonView(ctrl: ctrl),
          );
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
