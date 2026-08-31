import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../models/order_model.dart';
import '../providers/pos_provider.dart';
import '../widgets/app_drawer.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final posProvider = Provider.of<PosProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');


    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(activeRoute: '/orders'),
      appBar: AppBar(
        title: const Text('Daftar Pesanan'),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1_copy),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: Column(
        children: [
          // Orders List
          Expanded(
            child: posProvider.orders.isEmpty
                ? Center(
                    child: Text(
                      'Tidak ada pesanan dengan status ini.',
                      style: AppTextStyles.bodySmall,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: posProvider.orders.length,
                    itemBuilder: (context, index) {
                      final order = posProvider.orders[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: InkWell(
                          onTap: () {
                            _showOrderDetails(context, order, posProvider, currencyFormat, dateFormat);
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Row 1: Invoice & Status Badge
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      order.invoiceNumber,
                                      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                    _buildStatusBadge(order.status),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(color: AppColors.border),
                                const SizedBox(height: 12),

                                // Row 2: Customer Name & Payment Method
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Pelanggan',
                                          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          order.customerName,
                                          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Metode Pembayaran',
                                          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          order.paymentMethod,
                                          style: AppTextStyles.body.copyWith(
                                            color: order.paymentMethod == 'QRIS' ? AppColors.info : AppColors.success,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Row 3: Date & Total Amount
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      dateFormat.format(order.createdAt),
                                      style: AppTextStyles.caption,
                                    ),
                                    Text(
                                      currencyFormat.format(order.totalAmount),
                                      style: AppTextStyles.subtitle.copyWith(
                                        color: AppColors.primaryLight,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }


  Widget _buildStatusBadge(String status) {
    Color color;
    String text;

    switch (status) {
      case 'PENDING':
        color = AppColors.error;
        text = 'Belum Bayar';
        break;
      case 'PROSES':
        color = AppColors.warning;
        text = 'Diproses';
        break;
      case 'SELESAI':
        color = AppColors.success;
        text = 'Selesai';
        break;
      default:
        color = AppColors.textSecondary;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showOrderDetails(
    BuildContext context,
    OrderModel order,
    PosProvider provider,
    NumberFormat currencyFormat,
    DateFormat dateFormat,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return StatefulBuilder(builder: (context, setModalState) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Detail Transaksi',
                  style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(order.invoiceNumber, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
                    _buildStatusBadge(order.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  dateFormat.format(order.createdAt),
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),

                // Items list summary
                Text('Alat:', style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...order.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${item.serviceName} x ${item.qty}'),
                        Text(currencyFormat.format(item.subtotal)),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total', style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold)),
                    Text(
                      currencyFormat.format(order.totalAmount),
                      style: AppTextStyles.subtitle.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 20),

                // Actions buttons
                Row(
                  children: [
                    // Open/Print receipt button
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(context, '/receipt', arguments: order);
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Iconsax.receipt_2_copy, size: 18),
                            SizedBox(width: 8),
                            Text('Buka Nota'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Update status button (if not finished)
                    if (order.status != 'SELESAI')
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                          onPressed: () async {
                            await provider.updateOrderStatus(order.id, 'SELESAI');
                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Transaksi selesai & pakaian siap diambil!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Iconsax.tick_circle_copy, size: 18),
                              SizedBox(width: 8),
                              Text('Selesaikan'),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        });
      },
    );
  }
}
