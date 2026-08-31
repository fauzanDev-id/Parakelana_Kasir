import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../models/customer_model.dart';
import '../models/service_model.dart';
import '../providers/pos_provider.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final TextEditingController _qtyController = TextEditingController(text: "1");
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    final posProvider = Provider.of<PosProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    // Filter services based on search query
    final filteredServices = posProvider.services.where((service) {
      return service.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          service.category.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Transaksi Baru'),
        leading: IconButton(
          icon: const Icon(Iconsax.arrow_left_copy),
          onPressed: () {
            posProvider.clearCart();
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Iconsax.trash_copy, color: AppColors.error),
            onPressed: () {
              posProvider.clearCart();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Keranjang dikosongkan')),
              );
            },
          )
        ],
      ),
      body: Column(
        children: [
          // Row 1: Select Customer (tap to open search sheet)
          GestureDetector(
            onTap: () => _showCustomerSearchSheet(context, posProvider),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              color: AppColors.surface,
              child: Row(
                children: [
                  const Icon(Iconsax.user_copy, color: AppColors.textSecondary, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: posProvider.selectedCustomer != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                posProvider.selectedCustomer!.name,
                                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                              ),
                              if (posProvider.selectedCustomer!.phone.isNotEmpty &&
                                  posProvider.selectedCustomer!.phone != '-')
                                Text(
                                  posProvider.selectedCustomer!.phone,
                                  style: AppTextStyles.caption,
                                ),
                            ],
                          )
                        : posProvider.tempCustomerName.isNotEmpty
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    posProvider.tempCustomerName,
                                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    posProvider.tempCustomerPhone.isNotEmpty
                                        ? posProvider.tempCustomerPhone
                                        : 'Pelanggan baru',
                                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                  ),
                                ],
                              )
                            : Text(
                                'Pilih atau cari penyewa...',
                                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint),
                              ),
                  ),
                  if (posProvider.selectedCustomer != null || posProvider.tempCustomerName.isNotEmpty)
                    GestureDetector(
                      onTap: () => posProvider.selectCustomer(null),
                      child: const Icon(Icons.close, color: AppColors.textSecondary, size: 18),
                    )
                  else
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20),
                ],
              ),
            ),
          ),

          // Row 2: Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: const InputDecoration(
                hintText: 'Cari Alat...',
                prefixIcon: Icon(Iconsax.search_normal_copy, size: 18),
              ),
            ),
          ),

          // Row 3: Services Grid/List
          Expanded(
            child: filteredServices.isEmpty
                ? Center(
                    child: Text(
                      'Tidak ada alat ditemukan.',
                      style: AppTextStyles.bodySmall,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filteredServices.length,
                    itemBuilder: (context, index) {
                      final service = filteredServices[index];
                      final cartItemIndex = posProvider.cart.indexWhere((item) => item.serviceId == service.id);
                      final inCartQty = cartItemIndex >= 0 ? posProvider.cart[cartItemIndex].qty : 0.0;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: inCartQty > 0 ? AppColors.primary.withOpacity(0.5) : AppColors.border,
                            width: inCartQty > 0 ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.border,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      service.category,
                                      style: AppTextStyles.caption.copyWith(fontSize: 10),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    service.name,
                                    style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${currencyFormat.format(service.price)} / unit',
                                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.primaryLight),
                                  ),
                                ],
                              ),
                            ),

                            // Quantity Selector Controls
                            if (inCartQty > 0) ...[
                              IconButton(
                                icon: const Icon(Iconsax.minus_square_copy, color: AppColors.textSecondary),
                                onPressed: () {
                                  posProvider.addToCart(service, -0.5); // supports fractional units for weight
                                },
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  inCartQty.toStringAsFixed(inCartQty.truncateToDouble() == inCartQty ? 0 : 1),
                                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Iconsax.add_square_copy, color: AppColors.primary),
                                onPressed: () {
                                  posProvider.addToCart(service, 0.5);
                                },
                              ),
                            ] else ...[
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  backgroundColor: AppColors.primary.withOpacity(0.12),
                                  foregroundColor: AppColors.primary,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: () {
                                  _showQuantityDialog(context, service, posProvider);
                                },
                                child: const Text('Pilih'),
                              )
                            ]
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Row 4: Checkout bottom container
          if (posProvider.cart.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Payment Method Selector
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Metode Pembayaran', style: AppTextStyles.body),
                        Row(
                          children: [
                            ChoiceChip(
                              label: const Text('Tunai'),
                              selected: posProvider.paymentMethod == 'CASH',
                              onSelected: (val) {
                                if (val) posProvider.setPaymentMethod('CASH');
                              },
                              backgroundColor: AppColors.surfaceVariant,
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: posProvider.paymentMethod == 'CASH' ? Colors.black : AppColors.textSecondary,
                                fontWeight: posProvider.paymentMethod == 'CASH' ? FontWeight.bold : FontWeight.normal,
                              ),
                              checkmarkColor: Colors.black,
                            ),
                            const SizedBox(width: 12),
                            ChoiceChip(
                              label: const Text('QRIS'),
                              selected: posProvider.paymentMethod == 'QRIS',
                              onSelected: (val) {
                                if (val) posProvider.setPaymentMethod('QRIS');
                              },
                              backgroundColor: AppColors.surfaceVariant,
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: posProvider.paymentMethod == 'QRIS' ? Colors.black : AppColors.textSecondary,
                                fontWeight: posProvider.paymentMethod == 'QRIS' ? FontWeight.bold : FontWeight.normal,
                              ),
                              checkmarkColor: Colors.black,
                            ),
                          ],
                        )
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Summary Total
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Bayar', style: AppTextStyles.subtitle.copyWith(color: AppColors.textSecondary)),
                        Text(
                          currencyFormat.format(posProvider.cartTotal),
                          style: AppTextStyles.heading2.copyWith(color: AppColors.success, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Bayar/Selesai button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final order = await posProvider.checkout();
                          if (order != null && context.mounted) {
                            Navigator.pushReplacementNamed(
                              context,
                              '/receipt',
                              arguments: order,
                            );
                          }
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Iconsax.receipt_2_copy),
                            SizedBox(width: 12),
                            Text('Bayar & Simpan'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Dialog to enter exact weight / units
  void _showQuantityDialog(BuildContext context, ServiceModel service, PosProvider provider) {
    _qtyController.text = "1";
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Masukkan Jumlah', style: AppTextStyles.heading3),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alat: ${service.name}',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _qtyController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Jumlah (Kg / Unit / Satuan)',
                  hintText: 'Contoh: 3.5 atau 2',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                final qty = double.tryParse(_qtyController.text) ?? 1.0;
                if (qty > 0) {
                  provider.addToCart(service, qty);
                }
                Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _showCustomerSearchSheet(BuildContext context, PosProvider posProvider) {
    final searchController = TextEditingController();
    final phoneController = TextEditingController(text: posProvider.tempCustomerPhone);
    String query = '';
    bool isNewCustomer = false;
    String tempName = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            final filtered = posProvider.customers.where((c) {
              return c.name.toLowerCase().contains(query.toLowerCase()) ||
                  c.phone.contains(query);
            }).toList();

            isNewCustomer = query.isNotEmpty && filtered.isEmpty;
            tempName = query;

            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
                top: 16,
                left: 20,
                right: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Search field
                  TextField(
                    controller: searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Cari nama penyewa...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      filled: true,
                      fillColor: AppColors.surfaceVariant,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    style: AppTextStyles.body,
                    onChanged: (val) {
                      setSheetState(() {
                        query = val;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // Existing customers list
                  if (filtered.isNotEmpty) ...[
                    Text('Pelanggan Tersimpan', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.divider),
                        itemBuilder: (_, index) {
                          final customer = filtered[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            leading: CircleAvatar(
                              backgroundColor: AppColors.border,
                              child: Text(
                                customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text(customer.name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
                            subtitle: customer.phone.isNotEmpty && customer.phone != '-'
                                ? Text(customer.phone, style: AppTextStyles.caption)
                                : null,
                            onTap: () {
                              posProvider.selectCustomer(customer);
                              Navigator.pop(sheetContext);
                            },
                          );
                        },
                      ),
                    ),
                  ],

                  // New customer card (like the reference screenshot)
                  if (isNewCustomer) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            query,
                            style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Pelanggan baru — masukkan nomor WA',
                            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'Nomor WhatsApp',
                              hintText: '08xxxxxxxxxx',
                              filled: true,
                              fillColor: AppColors.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: AppColors.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: AppColors.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              onPressed: () {
                                posProvider.setTempCustomerName(query);
                                posProvider.setTempCustomerPhone(phoneController.text.trim());
                                Navigator.pop(sheetContext);
                              },
                              child: const Text('Lanjut', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Empty state
                  if (query.isEmpty && posProvider.customers.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'Belum ada pelanggan tersimpan.\nKetik nama untuk menambah baru.',
                          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textHint),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
