import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// A custom card payment method selector
class PaymentMethodSelector extends StatefulWidget {
  final ValueChanged<String> onMethodChanged;
  final VoidCallback? onCardInfoTap;

  const PaymentMethodSelector({
    super.key,
    required this.onMethodChanged,
    this.onCardInfoTap,
  });

  @override
  State<PaymentMethodSelector> createState() => _PaymentMethodSelectorState();
}

class _PaymentMethodSelectorState extends State<PaymentMethodSelector> {
  String _selectedMethod = 'visa';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Method',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _MethodChip(
              icon: Icons.credit_card,
              label: 'Visa',
              isSelected: _selectedMethod == 'visa',
              onTap: () {
                setState(() => _selectedMethod = 'visa');
                widget.onMethodChanged('visa');
              },
            ),
            const SizedBox(width: 12),
            _MethodChip(
              icon: Icons.payment,
              label: 'Mastercard',
              isSelected: _selectedMethod == 'mastercard',
              onTap: () {
                setState(() => _selectedMethod = 'mastercard');
                widget.onMethodChanged('mastercard');
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Additional card info button
        if (_selectedMethod != 'cash' && widget.onCardInfoTap != null)
          GestureDetector(
            onTap: widget.onCardInfoTap,
            child: Text(
              'Enter Card Details',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary.withValues(alpha: 0.8),
              ),
            ),
          ),
      ],
    );
  }
}

class _MethodChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _MethodChip._({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  factory _MethodChip({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) => _MethodChip._(icon: icon, label: label, isSelected: isSelected, onTap: onTap);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.outline,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
