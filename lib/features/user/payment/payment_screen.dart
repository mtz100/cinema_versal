import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/payment_method_selector.dart';
import '../../../core/widgets/ticket_pass_modal.dart';
import '../../../models/booking_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/booking_service.dart';
import '../../../services/payment_service.dart';

class PaymentScreen extends StatefulWidget {
  final BookingModel booking;
  final List<String> selectedSeats;
  final double totalPrice;
  final DateTime bookingDateTime;

  const PaymentScreen({
    super.key,
    required this.booking,
    required this.selectedSeats,
    required this.totalPrice,
    required this.bookingDateTime,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final PaymentService _paymentService = PaymentService();
  final BookingService _bookingService = BookingService();
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _cardNameController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  String _selectedMethod = 'visa';
  bool _isSaving = false;

  // Card format validation state
  bool _isCardValid = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill card name with user's username or email
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      _cardNameController.text = user.username.isNotEmpty ? user.username : user.email;
    }
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardNameController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  /// Formats card number as "XXXX XXXX XXXX XXXX" with spaces
  void _formatCardNumber(String value) {
    final cleanValue = value.replaceAll(RegExp(r'\D'), '');
    final formattedValue = <String>[];

    for (int i = 0; i < cleanValue.length && i < 16; i++) {
      if (i > 0 && i % 4 == 0) {
        formattedValue.add(' ');
      }
      formattedValue.add(cleanValue[i]);
    }

    final formatted = formattedValue.join();
    _cardNumberController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  /// Validates card expiry (MM/YY format)
  bool _validateExpiry(String value) {
    final cleanValue = value.replaceAll(RegExp(r'\D'), '');
    if (cleanValue.length != 4) return false;

    try {
      final month = int.parse(cleanValue.substring(0, 2));
      final year = int.parse('20${cleanValue.substring(2, 4)}');
      if (month < 1 || month > 12) return false;

      final now = DateTime.now();
      final expiry = DateTime(year, month);
      return expiry.isAfter(now);
    } catch (_) {
      return false;
    }
  }

  /// Validates card number using Luhn algorithm
  bool _validateCardNumber(String value) {
    final cleanValue = value.replaceAll(RegExp(r'\s'), '');
    if (cleanValue.length != 16) return false;

    // Luhn algorithm
    int sum = 0;
    bool doubleDigit = false;

    for (int i = cleanValue.length - 1; i >= 0; i--) {
      int digit = int.parse(cleanValue[i]);

      if (doubleDigit) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }

      sum += digit;
      doubleDigit = !doubleDigit;
    }

    return sum % 10 == 0;
  }

  /// Simplified validation for demo purposes (accepts any 16 digits)
  bool _validateCardNumberSimple(String value) {
    final cleanValue = value.replaceAll(RegExp(r'\s'), '');
    return cleanValue.length == 16 && RegExp(r'^\d{16}$').hasMatch(cleanValue);
  }

  void _onMethodChanged(String method) {
    setState(() => _selectedMethod = method);
  }

  Future<void> _processPayment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    // Check if payment method is cash
    if (_selectedMethod == 'cash') {
      setState(() => _isSaving = true);
      await _processCashPayment();
      return;
    }

    // Validate card details
    if (!_isCardValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter valid card details'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Get user info
      final user = context.read<AuthProvider>().user;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final seats = widget.selectedSeats.toList()..sort();
      final totalPrice = widget.totalPrice;

      // Step 1: Create booking (ticket) FIRST - this reserves the seats
      final booking = BookingModel(
        userId: user.uid,
        showtimeId: widget.booking.showtimeId,
        movieTitle: widget.booking.movieTitle,
        cinemaName: widget.booking.cinemaName,
        hallName: widget.booking.hallName,
        showtimeDateTime: widget.bookingDateTime,
        seats: seats,
        totalPrice: totalPrice,
        createdAt: DateTime.now(),
      );

      final bookedTicket = await _bookingService.bookSeats(
        showtimeId: widget.booking.showtimeId,
        userId: user.uid,
        selectedSeats: seats,
        bookingData: booking,
      );

      // Step 2: Create payment record (now we have a booking to link to)
      final payment = await _paymentService.createPayment(
        userId: user.uid,
        showtimeId: widget.booking.showtimeId,
        paymentMethod: _selectedMethod,
        cardNumber: _cardNumberController.text,
        cardName: _cardNameController.text,
        cardExpiry: _expiryController.text,
        cvv: _cvvController.text,
        cashAmount: null, // Not used for card payments
        bookingId: bookedTicket.id, // Link to the booking we just created
        status: 'pending',
      );

      // Step 3: Mark payment as completed and link with booking
      await _paymentService.updatePaymentStatus(payment.id, 'completed');

      // Show success dialog with QR Pass option
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: AppColors.success,
            size: 54,
          ),
          title: const Text('PAYMENT SUCCESSFUL!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Your payment has been processed successfully.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              _buildPaymentSummaryCard(),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context); // Close payment screen
                Navigator.pop(context); // Close seat selection
              },
              child: const Text('Done'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.qr_code),
              label: const Text('View QR Pass'),
              onPressed: () async {
                Navigator.pop(ctx);
                await TicketPassModal.show(context, bookedTicket);
                if (mounted) Navigator.pop(context);
              },
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel Booking'),
              onPressed: () async {
                Navigator.pop(ctx);
                Navigator.pop(context); // Close payment screen

                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Row(
                      children: [
                        Icon(Icons.cancel, color: AppColors.error),
                        SizedBox(width: 10),
                        Text('Cancel Booking?'),
                      ],
                    ),
                    content: const Text(
                      'Your booking will be cancelled and seats will be released.\n\n'
                      'You will need to make a new selection.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Keep Booking'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Yes, Cancel'),
                      ),
                    ],
                  ),
                );

                if (confirmed != true || !context.mounted) return;

                try {
                  await _bookingService.cancelBooking(bookedTicket, requestingUserId: user.uid);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Booking cancelled successfully'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to cancel booking: $error'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final errorMessage = error.toString().contains('permission-denied')
          ? 'You don\'t have permission to create payment. Please make sure you are signed in.'
          : 'Payment failed: $error';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Handles cash payment (no real payment processing)
  Future<void> _processCashPayment() async {
    try {
      // Get user info
      final user = context.read<AuthProvider>().user;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final seats = widget.selectedSeats.toList()..sort();
      final totalPrice = widget.totalPrice;

      // Step 1: Create booking (ticket) FIRST - this reserves the seats
      final booking = BookingModel(
        userId: user.uid,
        showtimeId: widget.booking.showtimeId,
        movieTitle: widget.booking.movieTitle,
        cinemaName: widget.booking.cinemaName,
        hallName: widget.booking.hallName,
        showtimeDateTime: widget.bookingDateTime,
        seats: seats,
        totalPrice: totalPrice,
        createdAt: DateTime.now(),
      );

      final bookedTicket = await _bookingService.bookSeats(
        showtimeId: widget.booking.showtimeId,
        userId: user.uid,
        selectedSeats: seats,
        bookingData: booking,
      );

      // Step 2: Create payment record (cash payment completed immediately)
      await _paymentService.createPayment(
        userId: user.uid,
        showtimeId: widget.booking.showtimeId,
        paymentMethod: 'cash',
        cardNumber: '',
        cardName: '',
        cardExpiry: '',
        cvv: '',
        cashAmount: totalPrice.toString(),
        bookingId: bookedTicket.id, // Link to the booking we just created
        status: 'completed',
      );

      // Show success dialog with QR Pass option
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: AppColors.success,
            size: 54,
          ),
          title: const Text('CASH PAYMENT COMPLETED!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Your seats have been reserved. Please show this booking confirmation to the cashier.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              _buildPaymentSummaryCard(),
              const SizedBox(height: 12),
              Text(
                'Please make cash payment of ${AppFormat.money(widget.totalPrice)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context); // Close payment screen
                Navigator.pop(context); // Close seat selection
              },
              child: const Text('Done'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.qr_code),
              label: const Text('View QR Pass'),
              onPressed: () async {
                Navigator.pop(ctx);
                await TicketPassModal.show(context, bookedTicket);
                if (mounted) Navigator.pop(context);
              },
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel Booking'),
              onPressed: () async {
                Navigator.pop(ctx);
                Navigator.pop(context); // Close payment screen

                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Row(
                      children: [
                        Icon(Icons.cancel, color: AppColors.error),
                        SizedBox(width: 10),
                        Text('Cancel Booking?'),
                      ],
                    ),
                    content: const Text(
                      'Your booking will be cancelled and seats will be released.\n\n'
                      'You will need to make a new selection.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Keep Booking'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Yes, Cancel'),
                      ),
                    ],
                  ),
                );

                if (confirmed != true || !context.mounted) return;

                try {
                  await _bookingService.cancelBooking(bookedTicket, requestingUserId: user.uid);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Booking cancelled successfully'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to cancel booking: $error'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment failed: $error'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _buildPaymentSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.receipt_long,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.booking.movieTitle,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${widget.booking.cinemaName} · ${widget.booking.hallName}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Text(
            'Seats: ${widget.selectedSeats.join(', ')}',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Total Paid: ${AppFormat.money(widget.totalPrice)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Method: ${_selectedMethod.toUpperCase()}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _selectedMethod == 'cash'
                  ? AppColors.textSecondary
                  : AppColors.success,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCash = _selectedMethod == 'cash';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Booking Summary Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.outline),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.movie_filter,
                          color: AppColors.gold,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.booking.movieTitle,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${widget.booking.cinemaName} · ${widget.booking.hallName}',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppFormat.dateTime(widget.bookingDateTime),
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Seats',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        widget.selectedSeats.join(', '),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        AppFormat.money(widget.totalPrice),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Payment Method Selector
            PaymentMethodSelector(
              onMethodChanged: _onMethodChanged,
            ),

            const SizedBox(height: 24),

            // Card Details Form (only shown for card payments)
            if (!isCash) ...[
              // Cardholder Name
              TextFormField(
                controller: _cardNameController,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  labelText: 'Cardholder Name',
                  hintText: 'Enter name as it appears on card',
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceHigh,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter cardholder name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Card Number
              TextFormField(
                controller: _cardNumberController,
                style: const TextStyle(fontSize: 15),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Card Number',
                  hintText: 'XXXX XXXX XXXX XXXX',
                  prefixIcon: const Icon(Icons.credit_card_outlined),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.content_copy),
                    onPressed: () {
                      // Copy card number (in production, only copy last 4)
                      Clipboard.setData(ClipboardData(text: _cardNumberController.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Card number copied'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceHigh,
                ),
                onChanged: (value) {
                  _formatCardNumber(value);
                  _isCardValid = _validateCardNumberSimple(_cardNumberController.text);
                  setState(() {});
                },
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter card number';
                  }
                  if (!_validateCardNumberSimple(value)) {
                    return 'Card number must be 16 digits';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Expiry and CVV row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _expiryController,
                      style: const TextStyle(fontSize: 15),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Expiry (MM/YY)',
                        hintText: 'MM/YY',
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceHigh,
                      ),
                      onChanged: (value) {
                        // Auto-format as MM/YY
                        final cleanValue = value.replaceAll(RegExp(r'\D'), '');
                        if (cleanValue.length >= 2) {
                          _expiryController.value = TextEditingValue(
                            text: '${cleanValue.substring(0, 2)}/${cleanValue.substring(2)}',
                            selection: TextSelection.collapsed(offset: 5),
                          );
                        }
                        _isCardValid = _validateExpiry(_expiryController.text);
                        setState(() {});
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter expiry';
                        }
                        if (!_validateExpiry(value)) {
                          return 'Invalid or expired date';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _cvvController,
                      style: const TextStyle(fontSize: 15),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'CVV',
                        hintText: '123',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceHigh,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter CVV';
                        }
                        if (value.length != 3) {
                          return 'CVV must be 3 digits';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Security notice
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.security_outlined,
                      size: 18,
                      color: AppColors.primary.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your card details are encrypted and securely stored. We only store the last 4 digits for reference.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),

            // Pay Button
            ElevatedButton(
              onPressed: _isSaving ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                backgroundColor: _isSaving
                    ? AppColors.surfaceHigh
                    : AppColors.gold,
                foregroundColor: Colors.black,
                disabledBackgroundColor: AppColors.surfaceHigh,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.black,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isCash ? 'Proceed to Cash Payment' : 'Pay ${AppFormat.money(widget.totalPrice)}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isCash ? Icons.money_rounded : Icons.payment,
                          size: 20,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
