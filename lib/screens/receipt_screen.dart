import 'dart:convert';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../models/order_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../services/bluetooth_printer_service.dart';

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  final _printerService = BluetoothPrinterService.instance;
  bool _isPrinting = false;

  @override
  Widget build(BuildContext context) {
    final order = ModalRoute.of(context)!.settings.arguments as OrderModel;
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

    final shopName = user?.receiptHeader ?? (user?.shopName ?? 'Parakelana');
    final shopPhone = user?.phone ?? '-';
    final shopAddress = user?.shopAddress ?? '';
    final footerText = user?.receiptFooter ?? 'Terima kasih telah menyewa alat di Parakelana.';
    final kasirName = user?.shopName ?? 'Kasir';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Nota Transaksi'),
        leading: IconButton(
          icon: const Icon(Iconsax.home_copy),
          onPressed: () => Navigator.pushReplacementNamed(context, '/dashboard'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              children: [
                // ==================== NOTA VISUAL ====================
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // === HEADER ===
                      if (user?.logoBase64 != null) ...[
                        ClipOval(
                          child: Image.memory(
                            base64Decode(user!.logoBase64!),
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        shopName.toUpperCase(),
                        style: GoogleFonts.courierPrime(
                          color: Colors.black,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shopPhone,
                        style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      if (shopAddress.isNotEmpty)
                        Text(
                          shopAddress,
                          style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      const SizedBox(height: 12),
                      _buildDashedLine(),
                      const SizedBox(height: 12),

                      // === PENYEWA ===
                      Text(
                        'Pelanggan:',
                        style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.customerName.toUpperCase(),
                        style: GoogleFonts.courierPrime(
                          color: Colors.black,
                          fontSize: 14, // Adjusted slightly to match physical print scale
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (order.customerPhone.isNotEmpty && order.customerPhone != '-') ...[
                        const SizedBox(height: 2),
                        Text(
                          order.customerPhone,
                          style: GoogleFonts.courierPrime(
                            color: Colors.black,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildDashedLine(),
                      const SizedBox(height: 12),

                      // === META INFO ===
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildMetaRowText('ID', order.invoiceNumber),
                            _buildMetaRowText('Kasir', kasirName),
                            _buildMetaRowText('Sewa', dateFormat.format(order.createdAt)),
                            _buildMetaRowText('Bayar', order.paymentMethod),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildDashedLine(),
                      const SizedBox(height: 12),

                      // === LAYANAN ===
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'LAYANAN:',
                          style: GoogleFonts.courierPrime(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...order.items.asMap().entries.map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        final qtyStr = item.qty.truncateToDouble() == item.qty
                            ? item.qty.toInt().toString()
                            : item.qty.toStringAsFixed(1);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}. ${item.serviceName}',
                                style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '   $qtyStr x ${currencyFormat.format(item.price)}',
                                    style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 12),
                                  ),
                                  Text(
                                    currencyFormat.format(item.subtotal),
                                    style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 4),
                      _buildDashedLine(),
                      const SizedBox(height: 12),

                      // === TOTAL ===
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('TOTAL', style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
                          Text(
                            currencyFormat.format(order.totalAmount),
                            style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Metode', style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 12)),
                          Text(order.paymentMethod, style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildDashedLine(),
                      const SizedBox(height: 12),

                      // === SUMMARY LIST ===
                      ...order.items.asMap().entries.map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        final qtyStr = item.qty.truncateToDouble() == item.qty
                            ? item.qty.toInt().toString()
                            : item.qty.toStringAsFixed(1);
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.0),
                            child: Text(
                              '${i + 1}. ${item.serviceName} - $qtyStr unit',
                              style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 12),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      _buildDashedLine(),
                      const SizedBox(height: 16),

                      // === FOOTER ===
                      Text(
                        footerText,
                        style: GoogleFonts.courierPrime(color: Colors.black, fontSize: 11),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ==================== ACTION BUTTONS ====================
                Row(
                  children: [
                    // Kirim WA
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => _sendWhatsApp(context, order, user),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Iconsax.message_copy, size: 20),
                            SizedBox(width: 8),
                            Text('Kirim WA', style: TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Cetak Nota
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isPrinting ? null : () => _handlePrint(context, order, user),
                        child: _isPrinting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Iconsax.printer_copy, size: 20),
                                  SizedBox(width: 8),
                                  Text('Cetak Nota', style: TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Kembali ke Dashboard
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  onPressed: () => Navigator.pushReplacementNamed(context, '/dashboard'),
                  child: const Text('Kembali ke Dashboard'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== HELPER WIDGETS ====================

  Widget _buildMetaRowText(String label, String value) {
    // Label padded to exactly 10 characters to perfectly align the colon
    final paddedLabel = label.padRight(10);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Text(
        '$paddedLabel: $value',
        style: GoogleFonts.courierPrime(
          color: Colors.black,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDashedLine() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final boxWidth = constraints.constrainWidth();
        const dashWidth = 5.0;
        final dashCount = (boxWidth / (2 * dashWidth)).floor();
        return Flex(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          direction: Axis.horizontal,
          children: List.generate(dashCount, (_) {
            return const SizedBox(
              width: dashWidth,
              height: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.grey),
              ),
            );
          }),
        );
      },
    );
  }

  // ==================== CETAK NOTA (BLUETOOTH THERMAL) ====================

  Future<void> _handlePrint(BuildContext context, OrderModel order, UserModel? user) async {
    // Check if already connected
    final connected = await _printerService.checkConnection();

    if (connected) {
      // Already connected, just print
      await _printReceipt(context, order, user);
    } else {
      // Try auto-connect first
      final autoConnected = await _printerService.tryAutoConnect();
      if (autoConnected) {
        await _printReceipt(context, order, user);
      } else {
        // Show printer selection dialog
        if (context.mounted) {
          _showPrinterDialog(context, order, user);
        }
      }
    }
  }

  Future<void> _showPrinterDialog(BuildContext context, OrderModel order, UserModel? user) async {
    List<BluetoothDevice> devices = [];
    bool isLoading = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // Load devices on first build
            if (isLoading) {
              _printerService.getPairedDevices().then((result) {
                setDialogState(() {
                  devices = result;
                  isLoading = false;
                });
              });
            }

            return AlertDialog(
              backgroundColor: AppColors.surfaceVariant,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  const Icon(Iconsax.printer_copy, color: AppColors.textPrimary, size: 22),
                  const SizedBox(width: 10),
                  Text('Pilih Printer', style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: isLoading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                      )
                    : devices.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Iconsax.bluetooth_copy, size: 48, color: AppColors.textHint),
                                const SizedBox(height: 12),
                                Text(
                                  'Tidak ada printer ditemukan.\nPastikan printer Bluetooth sudah di-pair dari Pengaturan HP Anda.',
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: devices.length,
                            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
                            itemBuilder: (context, index) {
                              final device = devices[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Iconsax.printer_copy, color: AppColors.textPrimary, size: 20),
                                ),
                                title: Text(
                                  device.name ?? 'Unknown Device',
                                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  device.address ?? '',
                                  style: AppTextStyles.caption.copyWith(color: AppColors.textHint),
                                ),
                                trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                                onTap: () async {
                                  Navigator.pop(dialogContext);

                                  // Show connecting snackbar
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Menghubungkan ke ${device.name}...'),
                                        backgroundColor: AppColors.surfaceVariant,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }

                                  final success = await _printerService.connect(device);
                                  if (success) {
                                    if (context.mounted) {
                                      await _printReceipt(context, order, user);
                                    }
                                  } else {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Gagal menghubungkan ke printer!'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  }
                                },
                              );
                            },
                          ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text('Batal', style: AppTextStyles.body.copyWith(color: AppColors.textSecondary)),
                ),
                if (!isLoading)
                  TextButton(
                    onPressed: () {
                      setDialogState(() => isLoading = true);
                    },
                    child: Text('Refresh', style: AppTextStyles.body.copyWith(color: AppColors.primary)),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _printReceipt(BuildContext context, OrderModel order, UserModel? user) async {
    setState(() => _isPrinting = true);

    final shopName = user?.receiptHeader ?? (user?.shopName ?? 'Parakelana');
    final shopPhone = user?.phone ?? '-';
    final shopAddress = user?.shopAddress ?? '';
    final footerText = user?.receiptFooter ?? 'Terima kasih telah menyewa alat di Parakelana.';
    final kasirName = user?.shopName ?? 'Kasir';

    final items = order.items.map((item) => {
      'name': item.serviceName,
      'qty': item.qty,
      'price': item.price,
      'subtotal': item.subtotal,
    }).toList();

    final success = await _printerService.printReceipt(
      logoBase64: user?.logoBase64,
      shopName: shopName,
      shopPhone: shopPhone,
      shopAddress: shopAddress,
      invoiceNumber: order.invoiceNumber,
      kasirName: kasirName,
      customerName: order.customerName,
      customerPhone: order.customerPhone,
      tanggalMasuk: order.createdAt,
      estimasiSelesai: order.updatedAt,
      paymentMethod: order.paymentMethod,
      status: order.status,
      items: items,
      totalAmount: order.totalAmount,
      footerText: footerText,
    );

    setState(() => _isPrinting = false);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Nota berhasil dicetak!' : 'Gagal mencetak nota. Cek koneksi printer.'),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  // ==================== KIRIM WHATSAPP ====================

  Future<void> _sendWhatsApp(BuildContext context, OrderModel order, UserModel? user) async {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd/MM/yyyy - HH:mm', 'id_ID');

    final shopName = user?.receiptHeader ?? (user?.shopName ?? 'Parakelana');
    final shopPhone = user?.phone ?? '-';

    final defaultTemplate = '''NOTA ELEKTRONIK
{shop_name}
HP : {shop_phone}
========================
No Nota :
{invoice}

Pelanggan :
{nama}

Tanggal Sewa   :
{tanggal}
========================
{items}
========================
Metode    : {metode}
========================
subTotal  = {subtotal}
Total     = {total}

- Kerusakan pada alat menjadi tanggung jawab penyewa
- Hitung dan periksa alat saat pengambilan''';

    // Use saved template only if it contains the new variables, otherwise use default
    final savedTemplate = user?.waTemplate;
    final template = (savedTemplate != null && savedTemplate.contains('{invoice}'))
        ? savedTemplate
        : defaultTemplate;

    // Generate items string
    final itemsBuffer = StringBuffer();
    for (int i = 0; i < order.items.length; i++) {
      final item = order.items[i];
      final qtyStr = item.qty.truncateToDouble() == item.qty
          ? item.qty.toInt().toString()
          : item.qty.toStringAsFixed(1);
      itemsBuffer.writeln('- ${item.serviceName}');
      itemsBuffer.writeln('  $qtyStr x ${currency.format(item.price)} = ${currency.format(item.subtotal)}');
      if (i < order.items.length - 1) {
        itemsBuffer.writeln();
      }
    }

    final message = template
        .replaceAll('{shop_name}', shopName)
        .replaceAll('{shop_phone}', shopPhone)
        .replaceAll('{invoice}', order.invoiceNumber)
        .replaceAll('{nama}', order.customerName)
        .replaceAll('{tanggal}', dateFormat.format(order.createdAt))
        .replaceAll('{items}', itemsBuffer.toString())
        .replaceAll('{metode}', order.paymentMethod)
        .replaceAll('{subtotal}', currency.format(order.totalAmount))
        .replaceAll('{total}', currency.format(order.totalAmount));

    // Format phone number
    var phone = order.customerPhone.trim();
    if (phone.startsWith('0')) {
      phone = '62${phone.substring(1)}';
    }

    final url = Uri.parse('https://wa.me/$phone?text=${Uri.encodeFull(message)}');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka WhatsApp!'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}
