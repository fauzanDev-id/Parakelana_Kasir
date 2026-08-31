import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../providers/auth_provider.dart';
import '../providers/pos_provider.dart';
import '../widgets/app_drawer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    // Load POS data when entering dashboard
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PosProvider>(context, listen: false).loadAllData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('EEEE, d MMMM yyyy', 'id_ID');

    final authProvider = Provider.of<AuthProvider>(context);
    final posProvider = Provider.of<PosProvider>(context);

    final shopName = authProvider.currentUser?.shopName ?? 'Toko Saya';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(activeRoute: '/dashboard'),
      body: SafeArea(
        child: posProvider.isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : RefreshIndicator(
                color: AppColors.primary,
                backgroundColor: AppColors.surface,
                onRefresh: () => posProvider.loadAllData(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Custom AppBar with Hamburger Menu Icon and Shop Profile
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Iconsax.menu_1_copy, size: 28, color: AppColors.textPrimary),
                            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                          ),
                        ],
                      ).animate().fadeIn(duration: 300.ms),

                      const SizedBox(height: 28),

                      // Premium Balance Card (Glassmorphism & Gradients)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: AppColors.balanceGradient,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border, width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.secondary.withOpacity(0.15),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Pemasukan Hari Ini',
                                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary.withOpacity(0.7)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Iconsax.arrow_up_copy, color: AppColors.success, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        'LIVE',
                                        style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              currencyFormat.format(posProvider.todaySales),
                              style: AppTextStyles.balanceAmount,
                            ),
                            const SizedBox(height: 20),
                            const Divider(color: AppColors.border),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Bulan Ini',
                                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      currencyFormat.format(posProvider.monthlySales),
                                      style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Selesai Hari Ini',
                                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${posProvider.todayTransactionCount} Transaksi',
                                      style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          ],
                        ),
                      ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.05),

                      const SizedBox(height: 32),

                      // Module Cards Grid Title
                      Text(
                        'Navigasi Menu',
                        style: AppTextStyles.heading3,
                      ).animate().fadeIn(delay: 250.ms),

                      const SizedBox(height: 16),

                      // 2x3 Grid Menu
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.1,
                        children: [
                          _buildMenuCard(
                            icon: Iconsax.card_copy,
                            label: 'Sewa Baru',
                            subLabel: 'Buat penyewaan',
                            color: AppColors.primary,
                            onTap: () => Navigator.pushNamed(context, '/transaction'),
                            delayIndex: 0,
                          ),
                          _buildMenuCard(
                            icon: Iconsax.add_square_copy,
                            label: 'Katalog Alat',
                            subLabel: 'Kelola daftar alat',
                            color: const Color(0xFF6C5CE7),
                            onTap: () => Navigator.pushNamed(context, '/add_service'),
                            delayIndex: 1,
                          ),
                          _buildMenuCard(
                            icon: Iconsax.document_text_copy,
                            label: 'Daftar Sewa',
                            subLabel: 'Lacak & update status',
                            color: AppColors.warning,
                            badgeCount: posProvider.pendingTransactionCount,
                            onTap: () => Navigator.pushNamed(context, '/orders'),
                            delayIndex: 2,
                          ),
                          _buildMenuCard(
                            icon: Iconsax.profile_2user_copy,
                            label: 'Penyewa',
                            subLabel: 'Database penyewa',
                            color: AppColors.success,
                            onTap: () => Navigator.pushNamed(context, '/customers'),
                            delayIndex: 3,
                          ),
                          _buildMenuCard(
                            icon: Iconsax.chart_copy,
                            label: 'Laporan',
                            subLabel: 'Grafik & ringkasan',
                            color: AppColors.info,
                            onTap: () => Navigator.pushNamed(context, '/reports'),
                            delayIndex: 4,
                          ),
                          _buildMenuCard(
                            icon: Iconsax.setting_copy,
                            label: 'Pengaturan',
                            subLabel: 'Konfigurasi toko',
                            color: AppColors.textSecondary,
                            onTap: () => Navigator.pushNamed(context, '/settings'),
                            delayIndex: 5,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String label,
    required String subLabel,
    required Color color,
    int badgeCount = 0,
    required VoidCallback onTap,
    required int delayIndex,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Icon wrapper with colored backdrop
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
                ),
                // Titles
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.subtitle.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subLabel,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                )
              ],
            ),
            if (badgeCount > 0)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: (300 + (delayIndex * 50)).ms).scale(begin: const Offset(0.95, 0.95), duration: 250.ms);
  }
}
