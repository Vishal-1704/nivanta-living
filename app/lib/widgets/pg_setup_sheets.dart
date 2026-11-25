import 'package:flutter/material.dart';
import '../core/app_controller.dart';
import 'common_widgets.dart';

/// Opens the modal sheet to create a new PG property under the organization.
void showAddPropertySheet(BuildContext context, AppController ctrl) {
  final nameCtrl = TextEditingController();
  final cityCtrl = TextEditingController(text: 'Gurugram');
  final addrCtrl = TextEditingController();
  final rateCtrl = TextEditingController(text: '10');

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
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
            TextField(
              controller: rateCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Electricity ₹ / Unit'),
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
  );
}

/// Opens the modal sheet to add a room and auto-generate its sharing beds.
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
      builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ctrl.t('add_room'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: propId,
                isExpanded: true,
                items: ctrl.properties
                    .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) => setS(() => propId = v!),
                decoration: const InputDecoration(labelText: 'Property'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: floorCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Floor No'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: roomCtrl,
                      decoration: const InputDecoration(labelText: 'Room No (e.g. 204)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: sharing,
                isExpanded: true,
                items: [1, 2, 3, 4]
                    .map((s) => DropdownMenuItem(value: s, child: Text('$s-Sharing')))
                    .toList(),
                onChanged: (v) => setS(() => sharing = v!),
                decoration: const InputDecoration(labelText: 'Beds / Sharing'),
              ),
              const SizedBox(height: 10),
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
  );
}
