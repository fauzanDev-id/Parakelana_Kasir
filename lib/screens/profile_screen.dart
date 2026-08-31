import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_drawer.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final joinDate = user != null ? DateFormat('dd MMMM yyyy', 'id_ID').format(user.createdAt) : '-';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(activeRoute: '/profile'),
      appBar: AppBar(
        title: const Text('Profil Saya'),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1_copy),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // Profile Avatar Card
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: user?.logoBase64 != null
                        ? CircleAvatar(
                            radius: 54,
                            backgroundColor: AppColors.surface,
                            backgroundImage: MemoryImage(base64Decode(user!.logoBase64!)),
                          )
                        : const CircleAvatar(
                            radius: 54,
                            backgroundColor: AppColors.surface,
                            child: Icon(Iconsax.user_copy, size: 48, color: AppColors.primary),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user?.shopName ?? 'Parakelana Kasir',
                    style: AppTextStyles.heading2.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user?.email ?? 'store@parakelana.com',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 36),

            // Profile Details Container
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildProfileRow(Iconsax.sms_copy, 'Email', user?.email ?? '-'),
                  const Divider(height: 32),
                  _buildProfileRow(Iconsax.call_copy, 'Nomor HP', user?.phone ?? '-'),
                  const Divider(height: 32),
                  _buildProfileRow(Iconsax.location_copy, 'Alamat Toko', user?.shopAddress ?? '-'),
                  const Divider(height: 32),
                  _buildProfileRow(Iconsax.calendar_1_copy, 'Bergabung Sejak', joinDate),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Logout & PIN Actions
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                minimumSize: const Size(double.infinity, 54),
              ),
              onPressed: () async {
                await authProvider.logout();
                if (context.mounted) {
                  Navigator.pushReplacementNamed(context, '/login');
                }
              },
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Iconsax.logout_copy),
                  SizedBox(width: 12),
                  Text('Keluar dari Akun'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
