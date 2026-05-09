 import 'package:flutter/material.dart';
import 'package:e_akshar/pages/add_sales.dart';
import 'package:e_akshar/pages/add_receipts.dart';
import 'package:e_akshar/pages/add_payment.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/pages/add_purchase.dart';

class AddVoucher extends StatefulWidget {
  final String? voucherType; //  Type of voucher (Sales, Payment, etc.)
  final String? voucherId; //  For editing existing voucher
   final bool startWithReceipt;
    final bool startWithPayment;
   final bool startWithPurchase;
  final Map<String, dynamic>? voucherData;
  final VoidCallback? onBack;
//  Existing voucher data

  const AddVoucher({
    super.key,
    this.voucherType,
    this.voucherId,
    this.voucherData,
    this.startWithReceipt = false,
    this.startWithPayment = false,
    this.startWithPurchase = false,
    this.onBack,
  });

  @override
  State<AddVoucher> createState() => _AddVoucherState();
}

class _AddVoucherState extends State<AddVoucher> {
  late String _currentVoucherType;
  late bool isMobile = false;
  late FocusNode _keyboardFocusNode;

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
    _currentVoucherType = allowedTypes.contains(incomingType) && incomingType.isNotEmpty ? incomingType : 'Sales';
    _keyboardFocusNode = FocusNode();
     if(widget.startWithReceipt){
      _currentVoucherType = 'Receipt';
    }
    if(widget.startWithPayment){
      _currentVoucherType = 'Payment';
    }
    if(widget.startWithPurchase){
      _currentVoucherType = 'Purchase';
    }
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
                  style: AppWidget.boldTextFieldStyle().copyWith(fontSize: 20),
                )
              : Text(
                  _getVoucherTitle(),
                  style: AppWidget.boldTextFieldStyle(),
                ),
          backgroundColor: const Color.fromARGB(255, 255, 255, 255),
          foregroundColor: Colors.white,
          actions: [
            //  Voucher type dropdown in app bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: DropdownButton<String>(
                value: _currentVoucherType,
                icon: const Icon(
                  Iconsax.arrow_down_1,
                  color: Color.fromARGB(126, 31, 43, 99),
                  size: 20,
                  weight: 30,
                ),
                dropdownColor: const Color.fromARGB(255, 255, 255, 255),
                underline: const SizedBox(),
                focusColor: const Color.fromARGB(255, 255, 255, 255),
                padding: EdgeInsets.symmetric(horizontal: 20),
                borderRadius: BorderRadius.circular(20),
                style: const TextStyle(
                  color: Color.fromARGB(255, 31, 44, 99),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                items: [
                  'Sales',
                  'Receipt',
                  'Payment',
                  'Purchase',
                  // 'Purchase',
                  // 'Receipt',
                  // 'Journal',
                  // 'Contra',
                  // 'Credit Note',
                  // 'Debit Note',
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
  void _toggleOrientation() {
  if (MediaQuery.of(context).orientation == Orientation.portrait) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  } else {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
}


  //  Render the appropriate child widget based on voucher type
  Widget _buildVoucherBody() {
    switch (_currentVoucherType) {
      case 'Sales':
  
        if (MediaQuery.of(context).size.width < 600) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
          
            children: [
              IconButton(onPressed:_toggleOrientation ,icon: Icon(Iconsax.rotate_right, size: 50,)),
              SizedBox(height: 30,),
              Text(
              'Rotate your device to create $_currentVoucherType vouchers',
              style: AppWidget.lightTextFieldStyle().copyWith(fontSize: 16),
              textAlign: TextAlign.center,
            ),

            ],
            ),
          );
        }

        return AddBills(
          billId: widget.voucherId,
          billData: widget.voucherData,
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




