import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../models/service_model.dart';
import '../providers/pos_provider.dart';
import '../widgets/app_drawer.dart';

class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({super.key});

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Text Controllers for Add/Edit Form
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _categoryController = TextEditingController();
  final _descController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final posProvider = Provider.of<PosProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(activeRoute: '/add_service'),
      appBar: AppBar(
        title: const Text('Katalog Alat'),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1_copy),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: posProvider.services.isEmpty
          ? Center(
              child: Text(
                'Belum ada alat. Klik tombol + untuk menambah.',
                style: AppTextStyles.bodySmall,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: posProvider.services.length,
              itemBuilder: (context, index) {
                final service = posProvider.services[index];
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  service.name,
                                  style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.border,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    service.category,
                                    style: AppTextStyles.caption.copyWith(fontSize: 10),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              service.description,
                              style: AppTextStyles.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${currencyFormat.format(service.price)} / unit',
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.primaryLight,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Iconsax.edit_2_copy, color: AppColors.info),
                        onPressed: () => _showFormDialog(context, posProvider, service: service),
                      ),
                      IconButton(
                        icon: const Icon(Iconsax.trash_copy, color: AppColors.error),
                        onPressed: () => _confirmDelete(context, posProvider, service.id),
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

  void _showFormDialog(BuildContext context, PosProvider provider, {ServiceModel? service}) {
    final isEdit = service != null;
    if (isEdit) {
      _nameController.text = service.name;
      _priceController.text = service.price.toStringAsFixed(0);
      _categoryController.text = service.category;
      _descController.text = service.description;
    } else {
      _nameController.clear();
      _priceController.clear();
      _categoryController.text = "Tenda"; // Default category
      _descController.clear();
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isEdit ? 'Edit Alat' : 'Tambah Alat Baru', style: AppTextStyles.heading3),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Nama Alat'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _categoryController,
                  decoration: const InputDecoration(labelText: 'Kategori (Tenda, Tas, dll)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descController,
                  decoration: const InputDecoration(labelText: 'Keterangan/Deskripsi'),
                  maxLines: 2,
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
                final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
                final category = _categoryController.text.trim();
                final desc = _descController.text.trim();

                if (name.isNotEmpty && price > 0) {
                  final newService = ServiceModel(
                    id: isEdit ? service.id : const Uuid().v4(),
                    name: name,
                    price: price,
                    category: category,
                    description: desc,
                    createdAt: isEdit ? service.createdAt : DateTime.now(),
                  );
                  provider.addOrUpdateService(newService);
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

  void _confirmDelete(BuildContext context, PosProvider provider, String serviceId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Hapus Alat'),
          content: const Text('Apakah Anda yakin ingin menghapus alat ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () {
                provider.deleteService(serviceId);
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
