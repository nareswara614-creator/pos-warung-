import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../db/app_database.dart';

class CrmScreen extends StatefulWidget {
  final AppDatabase db;
  final UserRole viewerRole;
  final String? storeId;
  final String? storeName;

  const CrmScreen({
    super.key,
    required this.db,
    required this.viewerRole,
    this.storeId,
    this.storeName,
  });

  @override
  State<CrmScreen> createState() => _CrmScreenState();
}

class _CrmScreenState extends State<CrmScreen> {
  final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  List<Customer> _customers = [];

  String get _storeId => widget.storeId ?? 'store_01';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await (widget.db.select(widget.db.customers)
          ..where((c) => c.storeId.equals(_storeId))
          ..orderBy([(c) => OrderingTerm.desc(c.debtBalance)]))
        .get();
    if (mounted) setState(() => _customers = rows);
  }

  Future<void> _addCustomer() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Pelanggan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama')),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'No. HP / WhatsApp'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await widget.db.into(widget.db.customers).insert(
                    CustomersCompanion.insert(
                      storeId: Value(_storeId),
                      name: nameCtrl.text.trim(),
                      phone: Value(phoneCtrl.text.trim()),
                      whatsappNumber: Value(phoneCtrl.text.trim()),
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _payDebt(Customer customer) async {
    final payCtrl = TextEditingController(text: customer.debtBalance.toString());

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Bayar Hutang - ${customer.name}'),
        content: TextField(
          controller: payCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Nominal Bayar (Rp)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final pay = int.tryParse(payCtrl.text) ?? 0;
              if (pay <= 0) return;
              final remaining = (customer.debtBalance - pay).clamp(0, 999999999);
              await (widget.db.update(widget.db.customers)
                    ..where((c) => c.id.equals(customer.id)))
                  .write(
                CustomersCompanion(
                  debtBalance: Value(remaining),
                  updatedAt: Value(DateTime.now()),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
            },
            child: const Text('Potong Hutang'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          itemCount: _customers.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, idx) {
            final c = _customers[idx];
            return ListTile(
              title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('HP: ${c.phone ?? '-'} • Poin: ${c.loyaltyPoints}'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Hutang: ${_rupiah.format(c.debtBalance)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: c.debtBalance > 0 ? Colors.red : Colors.grey,
                    ),
                  ),
                  if (c.debtBalance > 0)
                    const Text('Ketuk untuk bayar', style: TextStyle(fontSize: 11)),
                ],
              ),
              onTap: c.debtBalance > 0 ? () => _payDebt(c) : null,
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCustomer,
        icon: const Icon(Icons.person_add),
        label: const Text('Pelanggan'),
      ),
    );
  }
}
