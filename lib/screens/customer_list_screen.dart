import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../models/customer_model.dart';
import '../providers/pos_provider.dart';
import '../widgets/app_drawer.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();


  @override
  Widget build(BuildContext context) {
    final posProvider = Provider.of<PosProvider>(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(activeRoute: '/customers'),
      appBar: AppBar(
        title: const Text('Daftar Pelanggan'),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1_copy),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: posProvider.customers.isEmpty
          ? Center(
              child: Text(
                'Belum ada pelanggan. Klik tombol + untuk menambah.',
                style: AppTextStyles.bodySmall,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: posProvider.customers.length,
              itemBuilder: (context, index) {
                final customer = posProvider.customers[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        child: const Icon(Iconsax.user_copy, color: AppColors.primary, size: 20),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.name,
                              style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'HP: ${customer.phone}',
                              style: AppTextStyles.bodySmall,
                            ),

                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Iconsax.edit_2_copy, color: AppColors.info),
                        onPressed: () => _showFormDialog(context, posProvider, customer: customer),
                      ),
                      // Prevent deleting General Walk-in customer
                      if (!customer.name.contains('Umum') && !customer.name.contains('Walk-in'))
                        IconButton(
                          icon: const Icon(Iconsax.trash_copy, color: AppColors.error),
                          onPressed: () => _confirmDelete(context, posProvider, customer.id),
                        ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        child: const Icon(Iconsax.add_copy),
        onPressed: () => _showFormDialog(context, posProvider),
      ),
    );
  }

  void _showFormDialog(BuildContext context, PosProvider provider, {CustomerModel? customer}) {
    final isEdit = customer != null;
    if (isEdit) {
      _nameController.text = customer.name;
      _phoneController.text = customer.phone;

    } else {
      _nameController.clear();
      _phoneController.clear();

    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isEdit ? 'Edit Pelanggan' : 'Tambah Pelanggan Baru', style: AppTextStyles.heading3),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Nama Pelanggan'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Nomor WhatsApp / HP'),
                ),

              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () {
                final name = _nameController.text.trim();
                final phone = _phoneController.text.trim();


                if (name.isNotEmpty && phone.isNotEmpty) {
                  final newCustomer = CustomerModel(
                    id: isEdit ? customer.id : const Uuid().v4(),
                    name: name,
                    phone: phone,

                    createdAt: isEdit ? customer.createdAt : DateTime.now(),
                  );
                  provider.addOrUpdateCustomer(newCustomer);
                  Navigator.pop(context);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, PosProvider provider, String customerId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Hapus Pelanggan'),
          content: const Text('Apakah Anda yakin ingin menghapus pelanggan ini dari database?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                provider.deleteCustomer(customerId);
                Navigator.pop(context);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }
}
