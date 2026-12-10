import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

class ThermalPrinterService {
  BluetoothConnection? _connection;
  BluetoothDevice? connectedDevice;

  bool get isConnected => _connection != null && _connection!.isConnected;

  Future<List<BluetoothDevice>> getBondedDevices() async {
    try {
      return await FlutterBluetoothSerial.instance.getBondedDevices();
    } catch (_) {
      return [];
    }
  }

  Future<bool> connect(BluetoothDevice device) async {
    try {
      await disconnect();
      _connection = await BluetoothConnection.toAddress(device.address);
      connectedDevice = device;
      return isConnected;
    } catch (_) {
      connectedDevice = null;
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await _connection?.close();
    } catch (_) {}
    _connection = null;
    connectedDevice = null;
  }

  Future<bool> printReceipt({
    required String storeName,
    required String invoiceCode,
    required List> items,
    required int totalAmount,
    required int paidAmount,
    required int changeAmount,
    required String paymentLabel,
  }) async {
    if (!isConnected) return false;
    try {
      final sb = StringBuffer();
      sb.writeln(storeName.toUpperCase());
      sb.writeln('No: $invoiceCode');
      sb.writeln('Bayar: $paymentLabel');
      sb.writeln('--------------------------------');
      for (final item in items) {
        sb.writeln('${item['name']}');
        sb.writeln('  ${item['qty']} x ${item['price']} = ${item['subtotal']}');
      }
      sb.writeln('--------------------------------');
      sb.writeln('TOTAL   : Rp $totalAmount');
      sb.writeln('BAYAR   : Rp $paidAmount');
      sb.writeln('KEMBALI : Rp $changeAmount');
      sb.writeln('Terima kasih telah berbelanja!');
      sb.writeln('');
      sb.writeln('');

      _connection!.output.add(Uint8List.fromList(utf8.encode(sb.toString())));
      await _connection!.output.allSent;
      return true;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    disconnect();
  }
}
