import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../db/app_database.dart';

class ShiftScreen extends StatefulWidget {
  final AppDatabase db;
  final String storeId;
  final UserRole viewerRole;
  final VoidCallback? onShiftChanged;

  const ShiftScreen({
    super.key,
    required this.db,
    required this.storeId,
    required this.viewerRole,
    this.onShiftChanged,
  });

  @override
  State<ShiftScreen> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends State<ShiftScreen> {
  final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  List<Shift> _shifts = [];

  @override
  void initState() {
    super.initState();
    _loadShifts();
  }

  Future<void> _loadShifts() async {
    final rows = await (widget.db.select(widget.db.shifts)
          ..where((s) => s.storeId.equals(widget.storeId))
          ..orderBy([(s) => OrderingTerm.desc(s.openedAt)]))
        .get();
    if (mounted) setState(() => _shifts = rows);
  }

  Future<void> _openNewShift() async {
    final nameCtrl = TextEditingController(text: 'Kasir');
    final cashCtrl = TextEditingController(text: '100000');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka Shift Kasir'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Kasir')),
            TextField(
              controller: cashCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Modal Awal Laci (Rp)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final opening = (double.tryParse(cashCtrl.text) ?? 0).round();
              await widget.db.into(widget.db.shifts).insert(
                    ShiftsCompanion.insert(
                      storeId: Value(widget.storeId),
                      cashierName: nameCtrl.text.trim().isEmpty ? 'Kasir' : nameCtrl.text.trim(),
                      openingCash: Value(opening),
                      expectedCash: Value(opening),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadShifts();
              widget.onShiftChanged?.call();
            },
            child: const Text('Buka Shift'),
          ),
        ],
      ),
    );
  }

  Future<void> _closeShift(Shift shift) async {
    final actualCtrl = TextEditingController(text: shift.expectedCash.toString());

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tutup Shift - ${shift.cashierName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kas Seharusnya: ${_rupiah.format(shift.expectedCash)}'),
            const SizedBox(height: 12),
            TextField(
              controller: actualCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Uang Fisik di Laci (Rp)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final actual = (double.tryParse(actualCtrl.text) ?? 0).round();
              final variance = actual - shift.expectedCash;
              final now = DateTime.now();
              final shiftId = shift.id.toString();

              await (widget.db.update(widget.db.shifts)
                    ..where((s) => s.id.equals(int.tryParse(shiftId) ?? 0)))
                  .write(
                ShiftsCompanion(
                  actualCash: Value(actual),
                  cashVariance: Value(variance),
                  closedAt: Value(now),
                  updatedAt: Value(now),
                  isSynced: const Value(false),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              await _loadShifts();
              widget.onShiftChanged?.call();
            },
            child: const Text('Tutup Shift'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadShifts,
        child: ListView.builder(
          itemCount: _shifts.length,
          itemBuilder: (context, idx) {
            final s = _shifts[idx];
            final isOpen = s.closedAt == null;
            return ListTile(
              title: Text('${s.cashierName} (${isOpen ? 'AKTIF' : 'SELESAI'})'),
              subtitle: Text(
                'Modal: ${_rupiah.format(s.openingCash)} • Ekspektasi: ${_rupiah.format(s.expectedCash)}'
                '${!isOpen ? ' • Selisih: ${_rupiah.format(s.cashVariance ?? 0)}' : ''}',
              ),
              trailing: isOpen
                  ? OutlinedButton(
                      onPressed: () => _closeShift(s),
                      child: const Text('Tutup'),
                    )
                  : const Icon(Icons.check_circle, color: Colors.green),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNewShift,
        icon: const Icon(Icons.play_arrow),
        label: const Text('Buka Shift Baru'),
      ),
    );
  }
}
