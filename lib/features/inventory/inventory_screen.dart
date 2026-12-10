import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../db/app_database.dart';
import '../vision/vision_scan_screen.dart';

class InventoryScreen extends StatefulWidget {
  final AppDatabase db;
  final UserRole viewerRole;
  final String activeStoreId;

  const InventoryScreen({
    super.key,
    required this.db,
    required this.viewerRole,
    required this.activeStoreId,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  List<Product> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await (widget.db.select(widget.db.products)
          ..where((p) => p.storeId.equals(widget.activeStoreId))
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .get();
    if (mounted) setState(() => _items = rows);
  }

  Future<void> _openProductForm({Product? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    final hppCtrl = TextEditingController(
      text: (existing?.hppPerBaseUnit ?? existing?.costPrice ?? 0).toString(),
    );
    final sellCtrl = TextEditingController(
      text: (existing?.sellPricePerBaseUnit ?? existing?.basePrice ?? 0).toString(),
    );
    final stockCtrl = TextEditingController(
      text: (existing?.baseStock ?? 0).toString(),
    );

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Barang Baru' : 'Edit Barang'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama Barang'),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: barcodeCtrl,
                      decoration: const InputDecoration(labelText: 'Barcode'),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: () async {
                      final scanned = await Navigator.of(ctx).push<String>(
                        MaterialPageRoute(builder: (_) => const VisionScanScreen()),
                      );
                      if (scanned != null) barcodeCtrl.text = scanned;
                    },
                  ),
                ],
              ),
              TextField(
                controller: hppCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga Modal / HPP (Rp)'),
              ),
              TextField(
                controller: sellCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga Jual (Rp)'),
              ),
              TextField(
                controller: stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Stok'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final hpp = int.tryParse(hppCtrl.text) ?? 0;
              final sell = int.tryParse(sellCtrl.text) ?? 0;
              final stock = int.tryParse(stockCtrl.text) ?? 0;

              if (existing == null) {
                await widget.db.into(widget.db.products).insert(
                      ProductsCompanion.insert(
                        storeId: Value(widget.activeStoreId),
                        name: name,
                        barcode: Value(barcodeCtrl.text.trim().isEmpty ? null : barcodeCtrl.text.trim()),
                        basePrice: Value(sell),
                        costPrice: Value(hpp),
                        hppPerBaseUnit: Value(hpp),
                        sellPricePerBaseUnit: Value(sell),
                        baseStock: Value(stock),
                      ),
                    );
              } else {
                await (widget.db.update(widget.db.products)
                      ..where((p) => p.id.equals(existing.id)))
                    .write(
                  ProductsCompanion(
                    name: Value(name),
                    barcode: Value(barcodeCtrl.text.trim().isEmpty ? null : barcodeCtrl.text.trim()),
                    basePrice: Value(sell),
                    costPrice: Value(hpp),
                    hppPerBaseUnit: Value(hpp),
                    sellPricePerBaseUnit: Value(sell),
                    baseStock: Value(stock),
                    updatedAt: Value(DateTime.now()),
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = widget.viewerRole == UserRole.owner;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          itemCount: _items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, idx) {
            final p = _items[idx];
            final sell = p.sellPricePerBaseUnit > 0 ? p.sellPricePerBaseUnit : p.basePrice;
            return ListTile(
              title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                'Stok: ${p.baseStock}${p.barcode != null ? ' • ${p.barcode}' : ''}'
                '${isOwner ? ' • HPP: ${_rupiah.format(p.hppPerBaseUnit)}' : ''}',
              ),
              trailing: Text(
                _rupiah.format(sell),
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal),
              ),
              onTap: () => _openProductForm(existing: p),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Barang'),
      ),
    );
  }
}
