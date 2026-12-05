import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/app_controller.dart';
import '../../core/billing_math.dart';
import '../../core/photo_helper.dart';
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
    final bytes = await pickAndCompressPhoto(context, title: 'Capture Sub-Meter Photo');
    if (bytes != null && mounted) {
      setState(() => _photoBytes = bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.ctrl;
    final activePropId = c.activeCarePropertyId;
    final scopedRooms = activePropId == null
        ? c.rooms
        : c.rooms.where((r) => r.propertyId == activePropId).toList();
    if (scopedRooms.isEmpty) {
      return const Center(child: Text('No rooms configured for this PG yet.'));
    }

    if (_roomId == null || !scopedRooms.any((r) => r.id == _roomId)) {
      _roomId = scopedRooms.first.id;
    }
    final room = scopedRooms.firstWhere((r) => r.id == _roomId, orElse: () => scopedRooms.first);
    final prop = c.properties.firstWhere((p) => p.id == room.propertyId, orElse: () => c.properties.first);
    final occCount = c.activeTenanciesForRoom(room.id).length;

    final currentYm = '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
    final submittedRoomIds = c.meterReadings
        .where((m) => m.billingMonth == currentYm)
        .map((m) => m.roomId)
        .toSet();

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
        // Pending vs Submitted Room Chips (1-tap selection)
        const Text(
          'Tap a Room to Record Reading',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: scopedRooms.map((r) {
              final done = submittedRoomIds.contains(r.id);
              final selected = r.id == room.id;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  avatar: Icon(
                    done ? Icons.check_circle_rounded : Icons.schedule_rounded,
                    size: 16,
                    color: done ? AppTheme.success : AppTheme.warning,
                  ),
                  label: Text('Rm ${r.roomNo}'),
                  selected: selected,
                  onSelected: (_) => setState(() {
                    _roomId = r.id;
                    _newReadingCtrl.clear();
                    _photoBytes = null;
                  }),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetPickerField(
                  label: 'Room',
                  valueText: '${c.propertyName(room.propertyId)} · Room ${room.roomNo}',
                  onTap: () => showInSheetOptionPicker<String>(
                    context,
                    title: 'Select Room for Meter Entry',
                    selectedValue: room.id,
                    options: scopedRooms
                        .map((r) => PickerOption<String>(
                              value: r.id,
                              label: 'Room ${r.roomNo}',
                              subtitle: '${c.propertyName(r.propertyId)} · Last ${r.lastMeterReading.toStringAsFixed(0)}u',
                            ))
                        .toList(),
                    onSelected: (v) => setState(() {
                      _roomId = v;
                      _newReadingCtrl.clear();
                    }),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Reading Type',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: const [
                    ('monthly', 'Monthly Reading'),
                    ('move_in_snapshot', 'Move-In Snapshot'),
                    ('move_out_snapshot', 'Move-Out Snapshot'),
                  ].map((item) {
                    return ChoiceChip(
                      label: Text(item.$2, style: const TextStyle(fontSize: 12)),
                      selected: _readingType == item.$1,
                      onSelected: (_) => setState(() => _readingType = item.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.daylightCanvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Previous Locked Reading', style: TextStyle(fontWeight: FontWeight.w500)),
                      Text(
                        '${room.lastMeterReading.toStringAsFixed(0)} Units',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _newReadingCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'New Meter Reading'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickPhoto,
                  icon: Icon(_photoBytes != null ? Icons.check_circle : Icons.camera_alt_rounded),
                  label: Text(
                    _photoBytes != null
                        ? 'Meter Photo Compressed (${(_photoBytes!.length / 1024).round()} KB) ✓'
                        : 'Take Meter Photo (Optional)',
                  ),
                ),
                if (preview != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.successBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.successBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Units: ${preview.units.toStringAsFixed(0)} × ₹${prop.electricityRate.toStringAsFixed(0)} = ${inrFormat.format(preview.totalAmount)}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Split (${preview.effectiveOccupants} occupied): ${inrFormat.format(preview.perTenantShare)} / tenant',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.success, fontSize: 15),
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
                  child: const Text('Submit to Owner'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
