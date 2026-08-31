import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../providers/auth_provider.dart';
import '../providers/pos_provider.dart';

class AppDrawer extends StatelessWidget {
  final String activeRoute;

  const AppDrawer({super.key, required this.activeRoute});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    return Drawer(
      backgroundColor: AppColors.background,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: InkWell(
                onTap: () {
                  Navigator.pop(context); // Close drawer
                  if (activeRoute != '/profile') {
                    Navigator.pushNamed(context, '/profile');
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      if (user?.logoBase64 != null)
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.surfaceLight,
                          backgroundImage: MemoryImage(base64Decode(user!.logoBase64!)),
                        )
                      else
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.surfaceLight,
                          child: const Icon(
                            Iconsax.user_copy,
                            color: AppColors.textPrimary,
                            size: 24,
                          ),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.shopName ?? 'Parakelana',
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? 'parakelana@gmail.com',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                children: [
                  _buildDrawerItem(
                    context,
                    icon: Iconsax.grid_1_copy,
                    label: 'Dashboard',
                    route: '/dashboard',
                  ),
                  _buildDrawerItem(
                    context,
                    icon: Iconsax.card_copy,
                    label: 'Transaksi Baru',
                    route: '/transaction',
                  ),
                  _buildDrawerItem(
                    context,
                    icon: Iconsax.add_square_copy,
                    label: 'Katalog Alat',
                    route: '/add_service',
                  ),
                  _buildDrawerItem(
                    context,
                    icon: Iconsax.document_text_copy,
                    label: 'Daftar Sewa',
                    route: '/orders',
                  ),
                  _buildDrawerItem(
                    context,
                    icon: Iconsax.chart_2_copy,
                    label: 'Laporan',
                    route: '/reports',
                  ),
                  _buildDrawerItem(
                    context,
                    icon: Iconsax.profile_2user_copy,
                    label: 'Penyewa',
                    route: '/customers',
                  ),
                  _buildDrawerItem(
                    context,
                    icon: Iconsax.setting_copy,
                    label: 'Pengaturan',
                    route: '/settings',
                  ),
                ],
              ),
            ),

            // Drawer Footer (Logout)
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: InkWell(
                onTap: () async {
                  await authProvider.logout();
                  // Also clear POS data
                  if (context.mounted) {
                    Provider.of<PosProvider>(context, listen: false).clearAllData();
                    Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.error.withOpacity(0.3), width: 1),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Iconsax.logout_copy,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Keluar Akun',
                        style: AppTextStyles.button.copyWith(color: AppColors.error),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
  }) {
    final isSelected = activeRoute == route;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: ListTile(
        onTap: () {
          Navigator.pop(context); // close drawer
          if (!isSelected) {
            if (route == '/dashboard') {
              // Going back to dashboard clears the navigation stack
              Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
            } else {
              // Going to other pages pushes onto the stack
              Navigator.pushNamed(context, route);
            }
          }
        },
        selected: isSelected,
        selectedTileColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(
          icon,
          color: isSelected ? AppColors.primary : AppColors.textSecondary,
          size: 22,
        ),
        title: Text(
          label,
          style: AppTextStyles.subtitle.copyWith(
            color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
