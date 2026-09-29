// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:iconsax/iconsax.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:intl/intl.dart';
// import 'package:e_akshar/widget/snackbar.dart';

// class DebtorFollowupSheet extends StatefulWidget {
//   final String ledgerId;
//   final String ledgerName;
//   final double balance;
//   final String? phone;
//   final DocumentReference ledgerRef;

//   const DebtorFollowupSheet({
//     super.key,
//     required this.ledgerId,
//     required this.ledgerName,
//     required this.balance,
//     this.phone,
//     required this.ledgerRef,
//   });

//   static void show(BuildContext context, {
//     required String ledgerId,
//     required String ledgerName,
//     required double balance,
//     String? phone,
//     required DocumentReference ledgerRef,
//   }) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (_) => DebtorFollowupSheet(
//         ledgerId: ledgerId,
//         ledgerName: ledgerName,
//         balance: balance,
//         phone: phone,
//         ledgerRef: ledgerRef,
//       ),
//     );
//   }

//   @override
//   State<DebtorFollowupSheet> createState() => _DebtorFollowupSheetState();
// }

// class _DebtorFollowupSheetState extends State<DebtorFollowupSheet> {
//   final NumberFormat _amountFormatter = NumberFormat('#,##,##0.00', 'en_IN');
//   bool _isSaving = false;

//   Future<void> _makePhoneCall() async {
//     if (widget.phone == null || widget.phone!.isEmpty) {
//       CustomSnackBar.show(context, message: 'No phone number saved for this ledger.');
//        return;
//     }
//     final uri = Uri(scheme: 'tel', path: widget.phone);
//     if (await canLaunchUrl(uri)) {
//       await launchUrl(uri);
//     } else {
//       CustomSnackBar.show(context, message: 'Could not launch phone dialer.');
//     }
//   }

//   Future<void> _sendWhatsApp() async {
//     if (widget.phone == null || widget.phone!.isEmpty) {
//       CustomSnackBar.show(context, message: 'No phone number saved for this ledger.');
//       return;
//     }
    
//     // Format balance
//     final bal = _amountFormatter.format(widget.balance);
//     final text = 'Hello, this is a gentle reminder for your pending payment of ₹$bal. Please let us know when we can expect it. Thank you!';
    
//     // Clean phone number (strip spaces, add country code if needed)
//     String cleanPhone = widget.phone!.replaceAll(RegExp(r'\\D'), '');
//     if (cleanPhone.length == 10) {
//       cleanPhone = '91$cleanPhone'; // default to India if 10 digits
//     }

//     final uri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(text)}');
//     if (await canLaunchUrl(uri)) {
//       await launchUrl(uri, mode: LaunchMode.externalApplication);
//     } else {
//       CustomSnackBar.show(context, message: 'Could not launch WhatsApp.');
//     }
//   }

//   Future<void> _setPaymentPromise() async {
//     final DateTime? pickedDate = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now().add(const Duration(days: 1)),
//       firstDate: DateTime.now(),
//       lastDate: DateTime.now().add(const Duration(days: 365)),
//     );

//     if (pickedDate != null && mounted) {
//       // Ask for optional note
//       final noteController = TextEditingController();
//       final note = await showDialog<String>(
//         context: context,
//         builder: (context) => AlertDialog(
//           title: const Text('Add Note (Optional)'),
//           content: TextField(
//             controller: noteController,
//             decoration: const InputDecoration(hintText: 'e.g. Will pay after Diwali'),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context, null),
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               onPressed: () => Navigator.pop(context, noteController.text),
//               child: const Text('Save'),
//             ),
//           ],
//         ),
//       );

//       if (note != null) {
//         setState(() => _isSaving = true);
//         await widget.ledgerRef.update({
//           'followUpDate': Timestamp.fromDate(pickedDate),
//           'followUpNote': note.trim(),
//           'snoozeUntil': FieldValue.delete(), // clear snooze if any
//         });
//         if (mounted) {
//           Navigator.pop(context); // close sheet
//           CustomSnackBar.show(context, message: 'Payment promise saved');
//         }
//       }
//     }
//   }

//   Future<void> _snoozeAlerts(int days) async {
//     setState(() => _isSaving = true);
//     final snoozeDate = DateTime.now().add(Duration(days: days));
//     await widget.ledgerRef.update({
//       'snoozeUntil': Timestamp.fromDate(snoozeDate),
//       'followUpDate': FieldValue.delete(), // clear promise if snoozing
//       'followUpNote': FieldValue.delete(),
//     });
//     if (mounted) {
//       Navigator.pop(context);
//       CustomSnackBar.show(context, message: 'Alerts snoozed for $days days');
//     }
//   }

//   Future<void> _markResolved() async {
//     setState(() => _isSaving = true);
//     await widget.ledgerRef.update({
//       'snoozeUntil': FieldValue.delete(),
//       'followUpDate': FieldValue.delete(),
//       'followUpNote': FieldValue.delete(),
//       'milestoneNotified': [], // reset milestones
//     });
//     if (mounted) {
//       Navigator.pop(context);
//       CustomSnackBar.show(context, message: 'Follow-ups cleared');
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: EdgeInsets.only(
//         bottom: MediaQuery.of(context).viewInsets.bottom,
//         left: 16,
//         right: 16,
//         top: 24,
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       widget.ledgerName,
//                       style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//                     ),
//                     const SizedBox(height: 4),
//                     Text(
//                       'Outstanding: ₹${_amountFormatter.format(widget.balance)}',
//                       style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600),
//                     ),
//                   ],
//                 ),
//               ),
//               IconButton(
//                 icon: const Icon(Icons.close),
//                 onPressed: () => Navigator.pop(context),
//               ),
//             ],
//           ),
//           const Divider(height: 32),
          
//           if (_isSaving)
//             const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator()))
//           else ...[
//             ListTile(
//               leading: const CircleAvatar(backgroundColor: Colors.blue, child: Icon(Iconsax.call, color: Colors.white, size: 20)),
//               title: const Text('Call Party'),
//               subtitle: Text(widget.phone?.isNotEmpty == true ? widget.phone! : 'No phone number saved'),
//               onTap: _makePhoneCall,
//             ),
//             ListTile(
//               leading: CircleAvatar(backgroundColor: Colors.green.shade600, child: const Icon(Iconsax.message, color: Colors.white, size: 20)),
//               title: const Text('Send WhatsApp Reminder'),
//               onTap: _sendWhatsApp,
//             ),
//             ListTile(
//               leading: const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Iconsax.calendar, color: Colors.white, size: 20)),
//               title: const Text('Set Payment Promise'),
//               subtitle: const Text('Schedule a future follow-up date'),
//               onTap: _setPaymentPromise,
//             ),
            
//             const Padding(
//               padding: EdgeInsets.symmetric(vertical: 8.0),
//               child: Text('Snooze Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
//             ),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//               children: [
//                 ActionChip(
//                   label: const Text('1 Day'),
//                   avatar: const Icon(Iconsax.timer_1, size: 16),
//                   onPressed: () => _snoozeAlerts(1),
//                 ),
//                 ActionChip(
//                   label: const Text('3 Days'),
//                   avatar: const Icon(Iconsax.timer_1, size: 16),
//                   onPressed: () => _snoozeAlerts(3),
//                 ),
//                 ActionChip(
//                   label: const Text('1 Week'),
//                   avatar: const Icon(Iconsax.timer_1, size: 16),
//                   onPressed: () => _snoozeAlerts(7),
//                 ),
//               ],
//             ),
            
//             const Divider(height: 32),
//             Center(
//               child: TextButton.icon(
//                 icon: const Icon(Iconsax.tick_circle, color: Colors.grey),
//                 label: const Text('Clear Active Follow-ups', style: TextStyle(color: Colors.grey)),
//                 onPressed: _markResolved,
//               ),
//             ),
//             const SizedBox(height: 16),
//           ],
//         ],
//       ),
//     );
//   }
// }
