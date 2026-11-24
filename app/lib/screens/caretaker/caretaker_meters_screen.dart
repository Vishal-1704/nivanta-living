import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_controller.dart';
import '../../core/billing_math.dart';
import '../../core/theme.dart';
import '../../widgets/common_widgets.dart';

class CaretakerMetersScreen extends StatefulWidget {
  final AppController ctrl;
  const CaretakerMetersScreen({super.key, required this.ctrl});

  @override
  State<CaretakerMetersScreen> createState() => _CaretakerMetersScreenState();
}

class _CaretakerMetersScreenState extends State<CaretakerMetersScreen> {
  String? _roomId;
  String _readingType = 'monthly';
  final _newReadingCtrl = TextEditingController();
  Uint8List? _photoBytes;

  @override
  void dispose() {
    _newReadingCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (xfile != null) {
      final bytes = await xfile.readAsBytes();
      setState(() => _photoBytes = bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    if (c.rooms.isEmpty) {
      return const Center(child: Text('No rooms configured yet.'));
    }

    _roomId ??= c.rooms.first.id;
    final room = c.rooms.firstWhere((r) => r.id == _roomId, orElse: () => c.rooms.first);
    final prop = c.properties.firstWhere((p) => p.id == room.propertyId, orElse: () => c.properties.first);
    final occCount = c.activeTenanciesForRoom(room.id).length;

    final entered = double.tryParse(_newReadingCtrl.text);
    ElectricitySplitResult? preview;
    if (entered != null && entered >= room.lastMeterReading) {
      preview = BillingMath.calculateElectricitySplit(
        previousReading: room.lastMeterReading,
        currentReading: entered,
        ratePerUnit: prop.electricityRate,
        occupiedCount: occCount,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: room.id,
                  items: c.rooms
                      .map((r) => DropdownMenuItem(
                            value: r.id,
                            child: Text('${c.propertyName(r.propertyId)} · Room ${r.roomNo}'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() {
                    _roomId = v;
                    _newReadingCtrl.clear();
                  }),
                  decoration: const InputDecoration(labelText: 'Select Room'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _readingType,
                  items: const [
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly Reading')),
                    DropdownMenuItem(value: 'move_in_snapshot', child: Text('Move-In Snapshot')),
                    DropdownMenuItem(value: 'move_out_snapshot', child: Text('Move-Out Snapshot')),
                  ],
                  onChanged: (v) => setState(() => _readingType = v!),
                  decoration: const InputDecoration(labelText: 'Reading Type'),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c.t('previous_reading'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${room.lastMeterReading.toStringAsFixed(0)} Units',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newReadingCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: c.t('current_reading')),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickPhoto,
                  icon: Icon(_photoBytes != null ? Icons.check_circle_rounded : Icons.camera_alt_rounded),
                  label: Text(_photoBytes != null ? c.t('photo_attached') : c.t('attach_meter_photo')),
                ),
                if (preview != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c.t('units_consumed')}: ${preview.units.toStringAsFixed(0)} × ₹${prop.electricityRate.toStringAsFixed(0)} = ${inrFormat.format(preview.totalAmount)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${c.t('occupied_split')} (${preview.effectiveOccupants}): ${inrFormat.format(preview.perTenantShare)} / tenant',
                          style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.success, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: (preview == null || c.busy)
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            await c.submitMeterReading(
                              room: room,
                              currentReading: entered!,
                              ratePerUnit: prop.electricityRate,
                              readingType: _readingType,
                              photoBytes: _photoBytes,
                            );
                            if (mounted) {
                              setState(() {
                                _newReadingCtrl.clear();
                                _photoBytes = null;
                              });
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Submitted for Owner review!'),
                                  backgroundColor: AppTheme.success,
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(e.toString()),
                                  backgroundColor: AppTheme.danger,
                                ),
                              );
                            }
                          }
                        },
                  child: Text(c.t('submit_for_owner')),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
