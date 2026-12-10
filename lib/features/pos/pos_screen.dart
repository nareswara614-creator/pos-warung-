import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../db/app_database.dart';
import '../hardware/thermal_printer_service.dart';
import '../vision/ai_vision_service.dart';
import '../vision/vision_scan_screen.dart';

class _CartItem {
  final Product product;
  int qty;

  _CartItem({required this.product, this.qty = 1});

  int get unitPrice =>
      product.sellPricePerBaseUnit > 0 ? product.sellPricePerBaseUnit : product.basePrice;

  int get subtotal => unitPrice * qty;
}

class PosScreen extends StatefulWidget {
  final AppDatabase db;
  final ThermalPrinterService printerService;
  final UserRole viewerRole;
  final Shift? activeShift;
  final String? storeId;
  final String? storeName;
  final AiVisionService? visionService;

  const PosScreen({
    super.key,
    required this.db,
    required this.printerService,
    required this.viewerRole,
    this.activeShift,
    this.storeId,
    this.storeName,
    this.visionService,
  });

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _searchCtrl = TextEditingController();
  final Map<int, _CartItem> _cart = {};
  List<Product> _products = [];
  String _query = '';

  String get _storeId => widget.storeId ?? 'store_01';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    final list = await (widget.db.select(widget.db.products)
          ..where((p) => p.storeId.equals(_storeId))
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .get();
    if (mounted) {
      setState(() => _products = list);
    }
  }

  void _addToCart(Product product) {
    if (product.baseStock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok ${product.name} habis!')),
      );
      return;
    }
    setState(() {
      final existing = _cart[product.id];
      if (existing != null) {
        if (existing.qty < product.baseStock) {
          existing.qty += 1;
        }
      } else {
        _cart[product.id] = _CartItem(product: product, qty: 1);
      }
    });
  }

  Future<void> _scanBarcode() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => VisionScanScreen(
          db: widget.db,
          visionService: widget.visionService,
          storeId: _storeId,
        ),
      ),
    );

    if (!mounted || code == null || code.isEmpty) return;

    await _loadProducts();
    final matched = _products.where((p) => (p.barcode ?? '').trim() == code.trim()).toList();
    if (matched.isNotEmpty) {
      _addToCart(matched.first);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ditambahkan: ${matched.first.name}')),
        );
      }
    } else {
      _searchCtrl.text = code;
      setState(() => _query = code);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Barcode $code belum terdaftar di daftar barang.')),
        );
      }
    }
  }

  int get _totalAmount =>
      _cart.values.fold(0, (sum, item) => sum + item.subtotal);

  int get _totalItems =>
      _cart.values.fold(0, (sum, item) => sum + item.qty);

  Future<void> _showCheckoutSheet() async {
    if (_cart.isEmpty) return;

    PaymentMethod method = PaymentMethod.cash;
    Customer? selectedCustomer;
    final paidCtrl = TextEditingController(text: _totalAmount.toString());
    final customers = await (widget.db.select(widget.db.customers)
          ..where((c) => c.storeId.equals(_storeId)))
        .get();

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final paid = int.tryParse(paidCtrl.text) ?? 0;
            final change = method == PaymentMethod.hutang ? 0 : (paid - _totalAmount);

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Pembayaran (${_rupiah.format(_totalAmount)})',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<PaymentMethod>(
                    segments: const [
                      ButtonSegment(value: PaymentMethod.cash, label: Text('Tunai')),
                      ButtonSegment(value: PaymentMethod.qris, label: Text('QRIS')),
                      ButtonSegment(value: PaymentMethod.hutang, label: Text('Hutang')),
                    ],
                    selected: {method},
                    onSelectionChanged: (sel) {
                      setSheetState(() {
                        method = sel.first;
                        if (method == PaymentMethod.qris) {
                          paidCtrl.text = _totalAmount.toString();
                        } else if (method == PaymentMethod.hutang) {
                          paidCtrl.text = '0';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (customers.isNotEmpty)
                    DropdownButtonFormField<Customer>(
                      value: selectedCustomer,
                      decoration: const InputDecoration(
                        labelText: 'Pelanggan (Wajib jika Hutang)',
                        border: OutlineInputBorder(),
                      ),
                      items: customers
                          .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                          .toList(),
                      onChanged: (val) => setSheetState(() => selectedCustomer = val),
                    ),
                  if (method != PaymentMethod.hutang) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: paidCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Uang Diterima (Rp)',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      change >= 0
                          ? 'Kembalian: ${_rupiah.format(change)}'
                          : 'Kurang: ${_rupiah.format(change.abs())}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: change >= 0 ? Colors.teal : Colors.red,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Selesaikan Transaksi'),
                    onPressed: () async {
                      if (method == PaymentMethod.hutang && selectedCustomer == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Pilih pelanggan untuk transaksi hutang!')),
                        );
                        return;
                      }
                      if (method != PaymentMethod.hutang && paid < _totalAmount) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Uang bayar kurang dari total!')),
                        );
                        return;
                      }

                      await _processTransaction(
                        method: method,
                        paidAmount: method == PaymentMethod.hutang ? 0 : paid,
                        changeAmount: change > 0 ? change : 0,
                        customer: selectedCustomer,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _processTransaction({
    required PaymentMethod method,
    required int paidAmount,
    required int changeAmount,
    Customer? customer,
  }) async {
    final invoice = 'INV-${DateTime.now().millisecondsSinceEpoch}';
    final itemsSnapshot = _cart.values.toList();
    final total = _totalAmount;

    await widget.db.transaction(() async {
      final trxId = await widget.db.into(widget.db.transactions).insert(
            TransactionsCompanion.insert(
              storeId: Value(_storeId),
              invoiceCode: invoice,
              customerId: Value(customer?.id),
              shiftId: Value(widget.activeShift?.id),
              subtotal: Value(total),
              totalAmount: Value(total),
              paidAmount: Value(paidAmount),
              changeAmount: Value(changeAmount),
              paymentMethod: Value(method),
            ),
          );

      for (final item in itemsSnapshot) {
        await widget.db.into(widget.db.transactionItems).insert(
              TransactionItemsCompanion.insert(
                transactionId: trxId,
                productId: item.product.id,
                productName: item.product.name,
                qty: Value(item.qty),
                unitQty: Value(item.qty),
                unitPrice: Value(item.unitPrice),
                unitSellPrice: Value(item.unitPrice),
                subtotal: Value(item.subtotal),
                lineTotal: Value(item.subtotal),
              ),
            );

        final newStock = (item.product.baseStock - item.qty).clamp(0, 999999);
        await (widget.db.update(widget.db.products)
              ..where((p) => p.id.equals(item.product.id)))
            .write(ProductsCompanion(baseStock: Value(newStock)));
      }

      if (method == PaymentMethod.hutang && customer != null) {
        await (widget.db.update(widget.db.customers)
              ..where((c) => c.id.equals(customer.id)))
            .write(
          CustomersCompanion(
            debtBalance: Value(customer.debtBalance + total),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }

      if (widget.activeShift != null && method == PaymentMethod.cash) {
        await (widget.db.update(widget.db.shifts)
              ..where((s) => s.id.equals(widget.activeShift!.id)))
            .write(
          ShiftsCompanion(
            expectedCash: Value(widget.activeShift!.expectedCash + total),
          ),
        );
      }
    });

    if (widget.printerService.isConnected) {
      await widget.printerService.printReceipt(
        storeName: widget.storeName ?? 'POS Warung',
        invoiceCode: invoice,
        items: itemsSnapshot
            .map((e) => {
                  'name': e.product.name,
                  'qty': e.qty,
                  'price': e.unitPrice,
                  'subtotal': e.subtotal,
                })
            .toList(),
        totalAmount: total,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        paymentLabel: method.name.toUpperCase(),
      );
    }

    setState(() => _cart.clear());
    await _loadProducts();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Transaksi $invoice berhasil disimpan!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _products.where((p) {
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          (p.barcode ?? '').toLowerCase().contains(q) ||
          (p.sku ?? '').toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Cari nama barang atau barcode...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _scanBarcode,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan'),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadProducts,
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final product = filtered[index];
                final price = product.sellPricePerBaseUnit > 0
                    ? product.sellPricePerBaseUnit
                    : product.basePrice;
                final inCart = _cart[product.id]?.qty ?? 0;

                return ListTile(
                  title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${_rupiah.format(price)} • Stok: ${product.baseStock}'),
                  trailing: inCart == 0
                      ? IconButton(
                          icon: const Icon(Icons.add_shopping_cart, color: Colors.teal),
                          onPressed: () => _addToCart(product),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () {
                                setState(() {
                                  if (inCart <= 1) {
                                    _cart.remove(product.id);
                                  } else {
                                    _cart[product.id]!.qty -= 1;
                                  }
                                });
                              },
                            ),
                            Text('$inCart', style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => _addToCart(product),
                            ),
                          ],
                        ),
                  onTap: () => _addToCart(product),
                );
              },
            ),
          ),
        ),
        if (_cart.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.teal.shade50,
              border: Border(top: BorderSide(color: Colors.teal.shade200)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$_totalItems item di keranjang',
                          style: const TextStyle(fontSize: 12)),
                      Text(
                        _rupiah.format(_totalAmount),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _cart.clear()),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _showCheckoutSheet,
                  child: const Text('Bayar'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
