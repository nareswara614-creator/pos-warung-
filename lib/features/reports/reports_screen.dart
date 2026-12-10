import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../db/app_database.dart';

class ReportsScreen extends StatefulWidget {
  final AppDatabase db;
  final UserRole viewerRole;
  final String? storeId;
  final String? storeName;

  const ReportsScreen({
    super.key,
    required this.db,
    required this.viewerRole,
    this.storeId,
    this.storeName,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _dateFmt = DateFormat('dd MMM yyyy HH:mm');
  List<Transaction> _transactions = [];

  String get _storeId => widget.storeId ?? 'store_01';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await (widget.db.select(widget.db.transactions)
          ..where((t) => t.storeId.equals(_storeId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(50))
        .get();
    if (mounted) setState(() => _transactions = rows);
  }

  @override
  Widget build(BuildContext context) {
    final totalOmzet = _transactions.fold(0, (s, t) => s + t.totalAmount);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Penjualan Tercatat'),
                  const SizedBox(height: 4),
                  Text(
                    _rupiah.format(totalOmzet),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  Text('${_transactions.length} transaksi terakhir'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ..._transactions.map(
            (t) => ListTile(
              title: Text(t.invoiceCode),
              subtitle: Text('${_dateFmt.format(t.createdAt)} • ${t.paymentMethod.name.toUpperCase()}'),
              trailing: Text(
                _rupiah.format(t.totalAmount),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
