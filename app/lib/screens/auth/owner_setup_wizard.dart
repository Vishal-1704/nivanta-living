import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class OwnerSetupWizard extends StatefulWidget {
  final AppController ctrl;
  const OwnerSetupWizard({super.key, required this.ctrl});

  @override
  State<OwnerSetupWizard> createState() => _OwnerSetupWizardState();
}

class _OwnerSetupWizardState extends State<OwnerSetupWizard> {
  final _orgCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  bool _seedSample = true;

  @override
  void dispose() {
    _orgCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_orgCtrl.text.trim().isEmpty) return;
    try {
      await widget.ctrl.bootstrapOwnerOrg(
        orgName: _orgCtrl.text,
        upiId: _upiCtrl.text,
        seedSample: _seedSample,
      );
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    return Scaffold(
      appBar: BrandAppBar(ctrl: c, subtitle: c.t('setup_title')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(c.t('setup_title'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _orgCtrl,
                      decoration: InputDecoration(
                        labelText: c.t('pg_brand_name'),
                        hintText: 'e.g. Green Residency PG',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _upiCtrl,
                      decoration: InputDecoration(
                        labelText: c.t('owner_upi_id'),
                        hintText: 'e.g. rameshpg@okicici',
                      ),
                    ),
                    const SizedBox(height: 14),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _seedSample,
                      onChanged: (v) => setState(() => _seedSample = v),
                      title: Text(c.t('load_sample_pg'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: c.busy ? null : _create,
                      child: c.busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(c.t('create_workspace')),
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
