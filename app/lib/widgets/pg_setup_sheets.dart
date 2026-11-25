import 'package:flutter/material.dart';
import '../core/app_controller.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'common_widgets.dart';

/// Opens the modal sheet to create a new PG property under the organization.
void showAddPropertySheet(BuildContext context, AppController ctrl) {
  final nameCtrl = TextEditingController();
  final cityCtrl = TextEditingController(text: 'Gurugram');
  final addrCtrl = TextEditingController();
  final rateCtrl = TextEditingController(text: '10');
  final graceCtrl = TextEditingController(text: '7');

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ctrl.t('add_property'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Property Name')),
              const SizedBox(height: 10),
              TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City')),
              const SizedBox(height: 10),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Address')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: rateCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Electricity ₹/Unit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: graceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Grace Buffer (Days)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  try {
                    await ctrl.addProperty(
                      name: nameCtrl.text,
                      city: cityCtrl.text,
                      address: addrCtrl.text,
                      electricityRate: double.tryParse(rateCtrl.text) ?? 10,
                      defaultGraceDays: int.tryParse(graceCtrl.text) ?? 7,
                    );
                    if (context.mounted) showSnack(context, 'Property added!');
                  } catch (e) {
                    if (context.mounted) showSnack(context, e.toString(), isError: true);
                  }
                },
                child: Text(ctrl.t('save_changes')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Edits PG-wide universal settings (Electricity ₹/Unit & Rent Grace Buffer Days).
void showEditPropertySettingsSheet(BuildContext context, AppController ctrl, PgProperty prop) {
  final rateCtrl = TextEditingController(text: prop.electricityRate.toStringAsFixed(0));
  final graceCtrl = TextEditingController(text: '${prop.defaultGraceDays}');

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('PG Settings · ${prop.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text(
                'Grace buffer applies universally to all active residents and monthly rent bills in this PG.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: rateCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Electricity Rate (₹ / kWh Unit)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: graceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Rent Grace Buffer (Days)',
                  helperText: 'e.g. 7 = 1st-1st cycle is due by 8th; Join-date adds 7 days',
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await ctrl.updatePropertySettings(
                      propertyId: prop.id,
                      electricityRate: double.tryParse(rateCtrl.text) ?? prop.electricityRate,
                      defaultGraceDays: (int.tryParse(graceCtrl.text) ?? prop.defaultGraceDays).clamp(0, 25),
                    );
                    if (context.mounted) showSnack(context, 'PG rules & grace buffer updated!');
                  } catch (e) {
                    if (context.mounted) showSnack(context, e.toString(), isError: true);
                  }
                },
                child: const Text('Save PG Settings'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Opens the modal sheet to add a room and auto-generate its sharing beds.
/// Uses inline ChoiceChips instead of floating dropdown menus so overlays never leak over the sheet.
void showAddRoomSheet(BuildContext context, AppController ctrl, {String? initialPropertyId}) {
  if (ctrl.properties.isEmpty) {
    showSnack(context, 'Add a property first before creating rooms.', isError: true);
    return;
  }
  String propId = initialPropertyId ?? ctrl.properties.first.id;
  if (!ctrl.properties.any((p) => p.id == propId)) {
    propId = ctrl.properties.first.id;
  }
  final floorCtrl = TextEditingController(text: '1');
  final roomCtrl = TextEditingController();
  final rentCtrl = TextEditingController(text: '8500');
  final meterCtrl = TextEditingController(text: '0');
  int sharing = 2;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(ctrl.t('add_room'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                const Text('Property', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ctrl.properties
                      .map((p) => ChoiceChip(
                            label: Text(p.name, style: const TextStyle(fontSize: 12.5)),
                            selected: propId == p.id,
                            onSelected: (_) => setS(() => propId = p.id),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: floorCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Floor No', hintText: '1'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: roomCtrl,
                        decoration: const InputDecoration(labelText: 'Room No', hintText: '204'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Beds / Sharing',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [1, 2, 3, 4]
                      .map((s) => ChoiceChip(
                            label: Text('$s-Sharing', style: const TextStyle(fontSize: 12.5)),
                            selected: sharing == s,
                            onSelected: (_) => setS(() => sharing = s),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: rentCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: ctrl.t('monthly_rent')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: meterCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Initial Sub-Meter Reading (kWh)'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (roomCtrl.text.trim().isEmpty) return;
                    Navigator.pop(ctx);
                    try {
                      await ctrl.addRoomWithBeds(
                        propertyId: propId,
                        floorNo: int.tryParse(floorCtrl.text) ?? 1,
                        roomNo: roomCtrl.text,
                        sharingType: sharing,
                        defaultRent: double.tryParse(rentCtrl.text) ?? 8500,
                        initialMeterReading: double.tryParse(meterCtrl.text) ?? 0,
                      );
                      if (context.mounted) showSnack(context, 'Room ${roomCtrl.text.trim()} added!');
                    } catch (e) {
                      if (context.mounted) showSnack(context, e.toString(), isError: true);
                    }
                  },
                  child: Text(ctrl.t('save_changes')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
