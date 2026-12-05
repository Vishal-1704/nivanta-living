import 'package:flutter/material.dart';
import '../core/app_controller.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'common_widgets.dart';

const List<String> _canonicalPgCities = [
  'Gurugram',
  'Noida',
  'Greater Noida',
  'South Delhi',
  'North Delhi',
  'West Delhi',
  'East Delhi',
  'Ghaziabad',
  'Faridabad',
  'Lucknow',
  'Bengaluru',
  'Pune',
  'Hyderabad',
  'Mumbai',
  'Jaipur',
  'Chandigarh',
  'Kota',
];

String _toTitleCaseCity(String raw) {
  final words = raw.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}').join(' ');
}

/// Opens the modal sheet to create a new PG property under the organization.
void showAddPropertySheet(BuildContext context, AppController ctrl) {
  final nameCtrl = TextEditingController();
  final customCityCtrl = TextEditingController();
  final addrCtrl = TextEditingController();
  final rateCtrl = TextEditingController(text: '10');
  final graceCtrl = TextEditingController(text: '7');
  final noticeCtrl = TextEditingController(text: '${ctrl.org?.defaultNoticeDays ?? 30}');
  final caretakerPhoneCtrl = TextEditingController();

  final existingCities = ctrl.properties
      .map((p) => _toTitleCaseCity(p.city))
      .where((c) => c.isNotEmpty);
  final cityList = <String>{..._canonicalPgCities, ...existingCities}.toList()..sort();
  String selectedCity = 'Gurugram';
  const customCitySentinel = '__custom__';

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
                Text(ctrl.t('add_property'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Property Name')),
                const SizedBox(height: 10),
                SheetPickerField(
                  label: 'City / Location',
                  valueText: selectedCity == customCitySentinel ? 'Other City (Custom)' : selectedCity,
                  onTap: () => showInSheetOptionPicker<String>(
                    ctx,
                    title: 'Select PG City / Location',
                    selectedValue: selectedCity,
                    options: [
                      ...cityList.map((c) => PickerOption<String>(value: c, label: c)),
                      const PickerOption<String>(
                        value: customCitySentinel,
                        label: 'Other City (Type Custom)',
                        subtitle: 'Automatically formatted cleanly',
                      ),
                    ],
                    onSelected: (v) => setS(() => selectedCity = v),
                  ),
                ),
                if (selectedCity == customCitySentinel) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: customCityCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Enter City Name'),
                  ),
                ],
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: noticeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Notice Period (Days)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: caretakerPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Caretaker No. (Opt.)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    final finalCity = selectedCity == customCitySentinel
                        ? _toTitleCaseCity(customCityCtrl.text)
                        : selectedCity;
                    if (finalCity.isEmpty) {
                      showSnack(ctx, 'Select or enter a city name.', isError: true);
                      return;
                    }
                    Navigator.pop(ctx);
                    try {
                      await ctrl.addProperty(
                        name: nameCtrl.text,
                        city: finalCity,
                        address: addrCtrl.text,
                        electricityRate: double.tryParse(rateCtrl.text) ?? 10,
                        defaultGraceDays: (int.tryParse(graceCtrl.text) ?? 7).clamp(0, 25),
                        defaultNoticeDays: (int.tryParse(noticeCtrl.text) ?? 30).clamp(0, 90),
                        caretakerPhone: caretakerPhoneCtrl.text,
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
    ),
  );
}

/// Edits PG-wide universal settings (Electricity ₹/Unit, Grace Buffer Days, Notice Period & Caretaker Phone).
void showEditPropertySettingsSheet(BuildContext context, AppController ctrl, PgProperty prop) {
  final rateCtrl = TextEditingController(text: prop.electricityRate.toStringAsFixed(0));
  final graceCtrl = TextEditingController(text: '${prop.defaultGraceDays}');
  final noticeCtrl = TextEditingController(text: '${prop.defaultNoticeDays}');
  final caretakerPhoneCtrl = TextEditingController(text: prop.caretakerPhone);
  bool autoPublishMeters = prop.autoPublishMeters;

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
                Text('PG Settings · ${prop.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text(
                  'Electricity rate, rent grace buffer, notice period & caretaker contact apply to this PG.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Electricity (₹/kWh)'),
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: noticeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Notice Period (Days)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: caretakerPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Caretaker Phone'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-Publish Meter Bills After 1 Hour', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text(
                    'Gives a 1-hour window to edit caretaker readings before auto-sending bills on WhatsApp. Off = Manual Owner approval.',
                    style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                  value: autoPublishMeters,
                  onChanged: (v) => setS(() => autoPublishMeters = v),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await ctrl.updatePropertySettings(
                        propertyId: prop.id,
                        electricityRate: double.tryParse(rateCtrl.text) ?? prop.electricityRate,
                        defaultGraceDays: (int.tryParse(graceCtrl.text) ?? prop.defaultGraceDays).clamp(0, 25),
                        defaultNoticeDays: (int.tryParse(noticeCtrl.text) ?? prop.defaultNoticeDays).clamp(0, 90),
                        caretakerPhone: caretakerPhoneCtrl.text,
                        autoPublishMeters: autoPublishMeters,
                      );
                      if (context.mounted) showSnack(context, 'PG settings updated!');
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
