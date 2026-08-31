import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_drawer.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final _shopNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  
  final _receiptHeaderController = TextEditingController();
  final _receiptFooterController = TextEditingController();
  final _waTemplateController = TextEditingController();

  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  String? _base64Logo;
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    if (user != null) {
      _shopNameController.text = user.shopName;
      _phoneController.text = user.phone;
      _addressController.text = user.shopAddress;
      
      _receiptHeaderController.text = user.receiptHeader ?? 'PARAKELANA\nAdventure Community';
      _receiptFooterController.text = user.receiptFooter ?? 'Terima kasih telah menyewa alat kami.\nHarap kembalikan tepat waktu.';
      final _defaultWaTemplate = '''NOTA ELEKTRONIK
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

      // Use default if saved template is empty or doesn't contain the new variables
      final savedTemplate = user.waTemplate;
      if (savedTemplate != null && savedTemplate.contains('{invoice}')) {
        _waTemplateController.text = savedTemplate;
      } else {
        _waTemplateController.text = _defaultWaTemplate;
      }
      _base64Logo = user.logoBase64;
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 80,
      );
      
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64String = base64Encode(bytes);
        setState(() {
          _base64Logo = base64String;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih gambar: $e')),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    await authProvider.updateProfile(
      shopName: _shopNameController.text.trim(),
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      logoBase64: _base64Logo,
      receiptHeader: _receiptHeaderController.text.trim(),
      receiptFooter: _receiptFooterController.text.trim(),
      waTemplate: _waTemplateController.text.trim(),
    );
    
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengaturan berhasil disimpan!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(activeRoute: '/settings'),
      appBar: AppBar(
        title: const Text('Pengaturan & Profil'),
        leading: IconButton(
          icon: const Icon(Iconsax.menu_1_copy),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ================= SECTION 1: PROFIL & LOGO =================
            Text('Profil & Logo', style: AppTextStyles.heading3),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  // Logo Picker
                  Center(
                    child: Stack(
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border, width: 2),
                            image: _base64Logo != null
                                ? DecorationImage(
                                    image: MemoryImage(base64Decode(_base64Logo!)),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: _base64Logo == null
                              ? const Icon(Iconsax.gallery_add_copy, size: 40, color: AppColors.textSecondary)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Iconsax.camera_copy, size: 18, color: Colors.black),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _shopNameController,
                    decoration: const InputDecoration(labelText: 'Nama Rental / Toko'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Nomor HP Toko'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _addressController,
                    decoration: const InputDecoration(labelText: 'Alamat Toko'),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ================= SECTION 2: NOTA & WA =================
            Text('Kustomisasi Nota & WA', style: AppTextStyles.heading3),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _receiptHeaderController,
                    decoration: const InputDecoration(
                      labelText: 'Header Nota (Atas)',
                      hintText: 'Teks yang muncul di bawah logo',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _receiptFooterController,
                    decoration: const InputDecoration(
                      labelText: 'Footer Nota (Bawah)',
                      hintText: 'Syarat & ketentuan / Ucapan terima kasih',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  Text('Template Pesan WA', style: AppTextStyles.label),
                  const SizedBox(height: 8),
                  Text(
                    'Gunakan variabel: {shop_name}, {shop_phone}, {invoice}, {nama}, {tanggal}, {items}, {metode}, {subtotal}, {total}',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _waTemplateController,
                    decoration: const InputDecoration(
                      hintText: 'Masukkan template pesan WhatsApp...',
                    ),
                    maxLines: 8,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSaving 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                  : const Text('Simpan Pengaturan', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 36),

            // ================= SECTION 3: PIN =================
            Text('Keamanan', style: AppTextStyles.heading3),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    decoration: const InputDecoration(
                      labelText: 'Ubah PIN (4 Angka)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _confirmPinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 4,
                    decoration: const InputDecoration(
                      labelText: 'Konfirmasi PIN Baru',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
                      onPressed: () async {
                        final pin = _pinController.text;
                        final confirm = _confirmPinController.text;

                        if (pin.length != 4) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('PIN harus 4 angka!'), backgroundColor: AppColors.error),
                          );
                          return;
                        }

                        if (pin != confirm) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Konfirmasi PIN tidak cocok!'), backgroundColor: AppColors.error),
                          );
                          return;
                        }

                        final authProvider = Provider.of<AuthProvider>(context, listen: false);
                        final success = await authProvider.updatePin(pin);
                        if (success && context.mounted) {
                          _pinController.clear();
                          _confirmPinController.clear();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('PIN berhasil diperbarui!'), backgroundColor: AppColors.success),
                          );
                        }
                      },
                      child: const Text('Perbarui PIN'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
