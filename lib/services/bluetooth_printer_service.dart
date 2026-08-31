import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image/image.dart' as img;

// 58mm printer: 32 chars per line (font size 0), 16 chars per line (font size 1/2)
const int _lineWidth = 32;

class BluetoothPrinterService {
  BluetoothPrinterService._();
  static final BluetoothPrinterService instance = BluetoothPrinterService._();

  final BlueThermalPrinter _printer = BlueThermalPrinter.instance;

  BluetoothDevice? _connectedDevice;
  BluetoothDevice? get connectedDevice => _connectedDevice;

  bool _isConnected = false;
  bool get isConnected => _isConnected;

  /// Get list of paired Bluetooth devices
  Future<List<BluetoothDevice>> getPairedDevices() async {
    try {
      final devices = await _printer.getBondedDevices();
      return devices;
    } catch (e) {
      print('Error getting paired devices: $e');
      return [];
    }
  }

  /// Connect to a specific Bluetooth device
  Future<bool> connect(BluetoothDevice device) async {
    try {
      if (_isConnected) {
        await disconnect();
      }
      await _printer.connect(device);
      _connectedDevice = device;
      _isConnected = true;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_printer_address', device.address ?? '');
      await prefs.setString('last_printer_name', device.name ?? '');

      return true;
    } catch (e) {
      print('Error connecting to printer: $e');
      _isConnected = false;
      _connectedDevice = null;
      return false;
    }
  }

  /// Disconnect from the current printer
  Future<void> disconnect() async {
    try {
      await _printer.disconnect();
    } catch (e) {
      print('Error disconnecting: $e');
    }
    _isConnected = false;
    _connectedDevice = null;
  }

  /// Check current connection status
  Future<bool> checkConnection() async {
    try {
      _isConnected = await _printer.isConnected ?? false;
      if (!_isConnected) _connectedDevice = null;
      return _isConnected;
    } catch (e) {
      _isConnected = false;
      _connectedDevice = null;
      return false;
    }
  }

  /// Try to auto-reconnect to the last used printer
  Future<bool> tryAutoConnect() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastAddress = prefs.getString('last_printer_address');

      if (lastAddress == null || lastAddress.isEmpty) return false;

      final devices = await getPairedDevices();
      final lastDevice = devices.where((d) => d.address == lastAddress).firstOrNull;

      if (lastDevice != null) {
        return await connect(lastDevice);
      }
      return false;
    } catch (e) {
      print('Auto-connect failed: $e');
      return false;
    }
  }

  /// ─────────────────────────────────────────────────────────────────
  /// HELPER: Pad left-right for single line
  /// leftText on the left, rightText on the right, total width = [_lineWidth]
  /// ─────────────────────────────────────────────────────────────────
  String _padLeftRight(String left, String right, int width) {
    final total = width - right.length;
    if (total <= 0) return '$left $right';
    return left.padRight(total) + right;
  }

  /// ─────────────────────────────────────────────────────────────────
  /// HELPER: Print a solid separator line
  /// ─────────────────────────────────────────────────────────────────
  void _printSeparator() {
    _printer.printCustom('-------------------------------', 1, 1);
  }

  /// ─────────────────────────────────────────────────────────────────
  /// HELPER: Print a key-value row like "ID   : INV-123..."
  /// ─────────────────────────────────────────────────────────────────
  void _printKV(String key, String value) {
    // key is 5 chars padded, e.g. "ID   ", "Kasir", "Sewa "
    final keyPadded = key.padRight(5);
    _printer.printCustom('$keyPadded : $value', 1, 0);
  }

  /// ─────────────────────────────────────────────────────────────────
  /// MAIN: Print receipt to 58mm thermal printer
  /// ─────────────────────────────────────────────────────────────────
  Future<bool> printReceipt({
    String? logoBase64,
    required String shopName,
    required String shopPhone,
    required String shopAddress,
    required String invoiceNumber,
    required String kasirName,
    required String customerName,
    required String customerPhone,
    required DateTime tanggalMasuk,
    required DateTime? estimasiSelesai,
    required String paymentMethod,
    required String status,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    required String footerText,
  }) async {
    try {
      final connected = await checkConnection();
      if (!connected) return false;

      // ── LOGO ──────────────────────────────────────────────────────
      // The previous logo printed garbage because the image was too large for
      // the 384-dot limit of a 58mm printer, causing a buffer overflow.
      // We resize the image safely to 200px width and convert to JPG (which
      // is often more compatible with cheap thermal printers).
      if (logoBase64 != null) {
        try {
          final Uint8List rawBytes = base64Decode(logoBase64);
          
          // Decode image
          final img.Image? originalImage = img.decodeImage(rawBytes);
          
          if (originalImage != null) {
            // Resize to 160px width for a slightly smaller, more compact logo
            final img.Image resizedImage = img.copyResize(originalImage, width: 160);
            
            // Convert to grayscale to remove complex colors/transparency
            final img.Image grayscaleImage = img.grayscale(resizedImage);
            
            // Encode as JPG
            final Uint8List safeBytes = img.encodeJpg(grayscaleImage);
            
            // Save to temp file
            final tempDir = await getTemporaryDirectory();
            final logoFile = File('${tempDir.path}/receipt_logo_safe.jpg');
            await logoFile.writeAsBytes(safeBytes);
            
            // Print
            await _printer.printImage(logoFile.path);
          }
        } catch (e) {
          print('Error printing logo: $e');
        }
      }

      // ── HEADER ────────────────────────────────────────────────────
      final shopLines = shopName.split('\n');
      for (int i = 0; i < shopLines.length; i++) {
        final line = shopLines[i].trim().toUpperCase();
        if (line.isNotEmpty) {
          _printer.printCustom(line, 1, 1);
        }
      }

      if (shopPhone.isNotEmpty && shopPhone != '-') {
        _printer.printCustom(shopPhone, 1, 1);
      }
      if (shopAddress.isNotEmpty) {
        _printer.printCustom(shopAddress, 1, 1);
      }
      _printSeparator();

      // ── PELANGGAN ─────────────────────────────────────────────────
      _printer.printCustom('Pelanggan:', 1, 1);
      _printer.printCustom(customerName.toUpperCase(), 1, 1);
      if (customerPhone.isNotEmpty && customerPhone != '-') {
        _printer.printCustom(customerPhone, 1, 1);
      }
      _printSeparator();

      // ── META INFO ─────────────────────────────────────────────────
      _printKV('ID', invoiceNumber);
      _printKV('Kasir', kasirName);
      _printKV('Sewa', _formatDate(tanggalMasuk));
      _printKV('Bayar', paymentMethod);
      _printSeparator();

      // ── LAYANAN ───────────────────────────────────────────────────
      _printer.printCustom('LAYANAN:', 1, 0);
      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        final name = item['name'] as String;
        final qty = item['qty'] as double;
        final price = item['price'] as double;
        final subtotal = item['subtotal'] as double;

        final qtyStr = qty.truncateToDouble() == qty
            ? qty.toInt().toString()
            : qty.toStringAsFixed(1);
        final priceStr = 'Rp ${_formatCurrency(price)}';
        final subtotalStr = 'Rp ${_formatCurrency(subtotal)}';

        _printer.printCustom('${i + 1}. $name', 1, 0);
        // Using _padLeftRight + printCustom prevents the huge blank line
        // spacing that printLeftRight sometimes causes on certain printers.
        final qtyLine = _padLeftRight('   $qtyStr x $priceStr', subtotalStr, _lineWidth);
        _printer.printCustom(qtyLine, 1, 0);
      }
      _printSeparator();

      // ── TOTAL ─────────────────────────────────────────────────────
      final totalStr = 'Rp ${_formatCurrency(totalAmount)}';
      _printer.printLeftRight('TOTAL', totalStr, 1);
      _printer.printLeftRight('Metode', paymentMethod, 1);
      _printSeparator();

      // ── RINGKASAN ITEM ────────────────────────────────────────────
      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        final name = item['name'] as String;
        final qty = item['qty'] as double;
        final qtyStr = qty.truncateToDouble() == qty
            ? qty.toInt().toString()
            : qty.toStringAsFixed(1);
        _printer.printCustom('${i + 1}. $name - $qtyStr unit', 1, 0);
      }
      _printSeparator();

      // ── FOOTER ────────────────────────────────────────────────────
      for (final line in footerText.split('\n')) {
        _printer.printCustom(line.trim(), 1, 1);
      }

      // Feed & cut
      _printer.printNewLine();
      _printer.printNewLine();

      return true;
    } catch (e) {
      print('Error printing receipt: $e');
      return false;
    }
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final d = date.day.toString().padLeft(2, '0');
    final m = months[date.month - 1];
    final y = date.year.toString();
    final h = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$d $m $y, $h:$min';
  }

  String _formatCurrency(double value) {
    return value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }
}
