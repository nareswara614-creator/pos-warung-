import 'package:flutter/material.dart';
import '../../db/app_database.dart';
import '../hardware/thermal_printer_service.dart';

class PosScreen extends StatelessWidget {
  final AppDatabase db;
  final ThermalPrinterService printerService;
  final UserRole viewerRole;
  final Shift? activeShift;
  final String? storeId;
  final String? storeName;
  final String? shiftId;
  final String? cashierId;
  final String? cashierName;

  const PosScreen({
    super.key,
    required this.db,
    required this.printerService,
    required this.viewerRole,
    this.activeShift,
    this.storeId,
    this.storeName,
    this.shiftId,
    this.cashierId,
    this.cashierName,
  });

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Kasir POS Warung'),
      ),
    );
  }
}
