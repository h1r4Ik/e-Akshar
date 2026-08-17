import 'package:flutter/material.dart';
import 'package:e_akshar/pages/add_sales.dart';
import 'package:e_akshar/pages/add_receipts.dart';
import 'package:e_akshar/pages/add_payment.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/pages/add_purchase.dart';
import 'package:e_akshar/pages/add_debit_note.dart';
import 'package:e_akshar/pages/add_credit_note.dart';
import 'dart:io';

class AddVoucher extends StatefulWidget {
  final String? voucherType; //  Type of voucher (Sales, Payment, etc.)
  final String? voucherId; //  For editing existing voucher
  final bool startWithReceipt;
  final bool startWithPayment;
  final bool startWithPurchase;
  final bool startWithDebitNote;
  final bool startWithCreditNote;
  final Map<String, dynamic>? voucherData;
  final VoidCallback? onBack;
  final File? scannedPdfFile;
//  Existing voucher data

  const AddVoucher({
    super.key,
    this.voucherType,
    this.voucherId,
    this.voucherData,
    this.startWithReceipt = false,
    this.startWithPayment = false,
    this.startWithPurchase = false,
    this.startWithDebitNote = false,
    this.startWithCreditNote = false,
    this.onBack,
    this.scannedPdfFile,
  });

  @override
  State<AddVoucher> createState() => _AddVoucherState();
}

class _AddVoucherState extends State<AddVoucher>
    with SingleTickerProviderStateMixin {
  late String _currentVoucherType;
  late bool isMobile = false;
  late FocusNode _keyboardFocusNode;
  late final AnimationController _rotateController;
  @override
  void didUpdateWidget(covariant AddVoucher oldWidget) {
    super.didUpdateWidget(oldWidget);

    final incomingType = (widget.voucherType ?? '').toString();

    String newType = incomingType.isNotEmpty ? incomingType : 'Sales';

    if (widget.startWithReceipt) newType = 'Receipt';
    if (widget.startWithPayment) newType = 'Payment';
    if (widget.startWithPurchase) newType = 'Purchase';
    if (widget.startWithDebitNote) newType = 'Debit Note';
    if (widget.startWithCreditNote) newType = 'Credit Note';

    if (newType != _currentVoucherType) {
      setState(() {
        _currentVoucherType = newType;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    //  Default to Sales if no type specified
    //  Auto-focus on load

    // Ensure voucher type is valid; fall back to 'Sales' if unknown/empty
    const allowedTypes = [
      'Sales',
      'Receipt',
      'Payment',
      'Purchase',
      'Journal',
      'Contra',
      'Credit Note',
      'Debit Note'
    ];
    final incomingType = (widget.voucherType ?? '').toString();
    _currentVoucherType =
        allowedTypes.contains(incomingType) && incomingType.isNotEmpty
            ? incomingType
            : 'Sales';
    _keyboardFocusNode = FocusNode();
    if (widget.startWithReceipt) {
      _currentVoucherType = 'Receipt';
    }
    if (widget.startWithPayment) {
      _currentVoucherType = 'Payment';
    }
    if (widget.startWithPurchase) {
      _currentVoucherType = 'Purchase';
    }
    if (widget.startWithDebitNote) {
      _currentVoucherType = 'Debit Note';
    }
    if (widget.startWithCreditNote) {
      _currentVoucherType = 'Credit Note';
    }
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          Future.delayed(const Duration(milliseconds: 1200), () {
            if (mounted) {
              _rotateController.forward(from: 0);
            }
          });
        }
      })
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    // Use persistent focus node to avoid duplicate/disposed FocusNode errors
    if (MediaQuery.of(context).size.width < 600) {
      isMobile = true;
    }

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      child: Scaffold(
        appBar: AppBar(
          leading: widget.onBack != null
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios),
                  onPressed: widget.onBack,
                )
              : null,
          title: isMobile
              ? Text(
                  _getVoucherTitleMobile(),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 22,
                      color: Theme.of(context).textTheme.bodySmall?.color),
                )
              : Text(
                  _getVoucherTitle(),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color),
                ),
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
          foregroundColor: Theme.of(context).scaffoldBackgroundColor,
          actions: [
            //  Voucher type dropdown in app bar
            if(!isMobile)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: DropdownButton<String>(
                value: _currentVoucherType,
                icon: Icon(
                  Iconsax.arrow_down_1,
                  color: Theme.of(context).iconTheme.color,
                  size: 15,
                  weight: 30,
                ),
                dropdownColor: Theme.of(context).scaffoldBackgroundColor,
                underline: const SizedBox(),
                focusColor: Theme.of(context).scaffoldBackgroundColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                borderRadius: BorderRadius.circular(20),
                style: TextStyle(
                  color: Theme.of(context).secondaryHeaderColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                items: [
                  'Sales',
                  'Receipt',
                  'Payment',
                  'Purchase',
                  'Debit Note',
                  'Credit Note',
                ].map((String type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (String? newType) {
                  if (newType != null && newType != _currentVoucherType) {
                    setState(() {
                      _currentVoucherType = newType;
                    });
                  }
                },
              ),
            ),
          ],
        ),
        body: _buildVoucherBody(),
      ),
    );
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    _rotateController.dispose();
    // Reset orientation to system default when widget is disposed
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  //  Get appropriate title based on voucher type
  String _getVoucherTitle() {
    if (widget.voucherId != null) {
      return 'Edit $_currentVoucherType Voucher';
    }
    return 'Create $_currentVoucherType Voucher';
  }

  String _getVoucherTitleMobile() {
    if (widget.voucherId != null) {
      return '$_currentVoucherType Voucher';
    }
    return '$_currentVoucherType Voucher';
  }

  //  Render the appropriate child widget based on voucher type
  Widget _buildVoucherBody() {
    switch (_currentVoucherType) {
      case 'Sales':
        // if (MediaQuery.of(context).size.width < 600) {
        //   return Center(
        //     child: Column(
        //       mainAxisAlignment: MainAxisAlignment.center,
        //       children: [
        //         GestureDetector(
        //           onTap: _toggleOrientation,
        //           child: AnimatedBuilder(
        //             animation: _rotateController,
        //             child:  Icon(
        //               FontAwesomeIcons.mobile,
        //               size: 58,
        //               color: Theme.of(context).iconTheme.color,
        //             ),
        //             builder: (context, child) {
        //               return Transform.rotate(
        //                 angle: _rotateController.value * 1.583185307179586,
        //                 child: child,
        //               );
        //             },
        //           ),
        //         ),
        //         const SizedBox(
        //           height: 30,
        //         ),
        //         Text(
        //           'Rotate your device to continue..',
        //           style: Theme.of(context)
        //               .textTheme
        //               .bodyLarge
        //               ?.copyWith(fontSize: 17),
        //           textAlign: TextAlign.center,
        //         ),
        //       ],
        //     ),
        //   );
        // }

        return AddBills(
          billId: widget.voucherId,
          billData: widget.voucherData,
          scannedPdfFile: widget.scannedPdfFile,
        );

      case 'Purchase':
        return PurchaseVoucherScreen(
          purchaseId: widget.voucherId,
          purchaseData: widget.voucherData,
        );
      case 'Receipt':
        return AddReceipt(
          receiptId: widget.voucherId,
          receiptData: widget.voucherData,
        );
      case 'Payment':
        return AddPayment(
          paymentId: widget.voucherId,
          paymentData: widget.voucherData,
        );

      case 'Debit Note':
        return AddDebitNote(
          noteId: widget.voucherId,
          noteData: widget.voucherData,
        );

      case 'Credit Note':
        return AddCreditNote(
          noteId: widget.voucherId,
          noteData: widget.voucherData,
        );

      case 'Journal':
      case 'Contra':
        return _buildComingSoon(_currentVoucherType);

      default:
        return _buildComingSoon(_currentVoucherType);
    }
  }

  //  Coming soon placeholder for vouchers not yet implemented
  Widget _buildComingSoon(String voucherType) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.construction,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 20),
          Text(
            '$voucherType Vouchers',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Coming Soon!',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}
