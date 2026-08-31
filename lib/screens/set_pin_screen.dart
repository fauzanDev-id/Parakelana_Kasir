import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_colors.dart';
import '../config/theme/app_text_styles.dart';
import '../providers/auth_provider.dart';

class SetPinScreen extends StatefulWidget {
  const SetPinScreen({super.key});

  @override
  State<SetPinScreen> createState() => _SetPinScreenState();
}

class _SetPinScreenState extends State<SetPinScreen> {
  final TextEditingController _pinController = TextEditingController();
  bool _hasError = false;
  String _errorMessage = "";
  String _firstPin = "";
  bool _isConfirming = false;

  void _onPinComplete(String pin) async {
    if (!_isConfirming) {
      // Step 1: Set first PIN
      setState(() {
        _firstPin = pin;
        _isConfirming = true;
        _pinController.clear();
        _errorMessage = "";
      });
    } else {
      // Step 2: Confirm PIN
      if (pin == _firstPin) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final success = await authProvider.updatePin(pin);
        if (success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PIN berhasil disimpan!'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
          // Navigate to root to trigger rebuild — since PIN is now set,
          // main.dart will route to Dashboard instead of SetPinScreen
          Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
        }
      } else {
        // PINs do not match
        setState(() {
          _hasError = true;
          _errorMessage = "PIN tidak cocok. Silakan coba lagi.";
          _pinController.clear();
          _firstPin = "";
          _isConfirming = false;
        });
        
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) {
            setState(() {
              _hasError = false;
            });
          }
        });
      }
    }
  }

  void _keypadPress(String value) {
    if (_pinController.text.length < 4) {
      setState(() {
        _pinController.text += value;
      });
      if (_pinController.text.length == 4) {
        _onPinComplete(_pinController.text);
      }
    }
  }

  void _keypadDelete() {
    if (_pinController.text.isNotEmpty) {
      setState(() {
        _pinController.text = _pinController.text.substring(0, _pinController.text.length - 1);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                // Icon logo
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: const Icon(
                    Iconsax.shield_tick_copy,
                    color: AppColors.primary,
                    size: 42,
                  ),
                ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),

                const SizedBox(height: 24),

                Text(
                  _isConfirming ? "Konfirmasi PIN" : "Buat PIN Baru",
                  style: AppTextStyles.heading2,
                  textAlign: TextAlign.center,
                ).animate(target: _isConfirming ? 1 : 0).fadeIn(),

                const SizedBox(height: 8),

                Text(
                  _isConfirming
                      ? "Masukkan kembali PIN untuk konfirmasi"
                      : "Buat 4 digit PIN untuk mengamankan kasir Anda",
                  style: AppTextStyles.bodySmall,
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 300.ms),

                const SizedBox(height: 32),

                // Visual Pin Indicator
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: PinCodeTextField(
                    appContext: context,
                    length: 4,
                    obscureText: true,
                    obscuringCharacter: '●',
                    animationType: AnimationType.fade,
                    controller: _pinController,
                    readOnly: true,
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.circle,
                      fieldHeight: 20,
                      fieldWidth: 20,
                      activeFillColor: AppColors.primary,
                      inactiveFillColor: AppColors.surfaceVariant,
                      selectedFillColor: AppColors.primary.withOpacity(0.5),
                      activeColor: AppColors.primary,
                      inactiveColor: AppColors.border,
                      selectedColor: AppColors.primary,
                    ),
                    onChanged: (_) {},
                  ),
                )
                .animate(target: _hasError ? 1 : 0)
                .shake(hz: 8, curve: Curves.easeInOut),

                // Error message
                if (_errorMessage.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _hasError ? AppColors.error : AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],

                const Spacer(flex: 1),

                // Custom Keypad
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.3,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      if (index == 9) {
                        return Container();
                      }
                      if (index == 10) {
                        return _buildKeypadButton("0");
                      }
                      if (index == 11) {
                        return InkWell(
                          onTap: _keypadDelete,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.backspace_outlined,
                                color: AppColors.textPrimary,
                                size: 24,
                              ),
                            ),
                          ),
                        );
                      }
                      return _buildKeypadButton("${index + 1}");
                    },
                  ),
                ).animate().slideY(begin: 0.1, duration: 300.ms, curve: Curves.easeOut),

                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton(String digit) {
    return InkWell(
      onTap: () => _keypadPress(digit),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Center(
          child: Text(
            digit,
            style: AppTextStyles.heading2.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
