// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:provider/provider.dart';
// import 'package:e_akshar/providers/account_provider.dart';
// import 'package:intl/intl.dart';
// import 'package:e_akshar/pages/accountledger.dart';
// import 'package:iconsax/iconsax.dart';

// class PendingDuesScreen extends StatefulWidget {
//   const PendingDuesScreen({super.key});

//   @override
//   State<PendingDuesScreen> createState() => _PendingDuesScreenState();
// }

// class _PendingDuesScreenState extends State<PendingDuesScreen> {
//   final NumberFormat _amountFormatter = NumberFormat('#,##,##0.00', 'en_IN');
//   bool _isLoading = true;
//   List<Map<String, dynamic>> _criticalLedgers = [];
//   List<Map<String, dynamic>> _inactiveLedgers = [];
  
//   static const double _highValueThreshold = 100000;

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     _loadDues();
//   }

//   Future<void> _loadDues() async {
//     setState(() => _isLoading = true);
//     try {
//       final accountId = Provider.of<AccountProvider>(context, listen: false).activeAccountId;
//       final snap = await FirebaseFirestore.instance
//           .collection('accounts')
//           .doc(accountId)
//           .collection('ledgers')
//           .get();

//       List<Map<String, dynamic>> allDebtors = [];
//       for (var doc in snap.docs) {
//         final data = doc.data();
//         final gp = data['groupPath'];
//         final isDebtor = gp is List 
//             ? gp.contains('Sundry Debtors') 
//             : (gp?.toString().contains('Sundry Debtors') ?? false);
        
//         final balance = (data['closingBalance'] ?? 0).toDouble();
//         if (isDebtor && balance > 0) {
//           allDebtors.add({...data, 'id': doc.id});
//         }
//       }

//       // Sort by score descending
//       allDebtors.sort((a, b) => ((b['score'] ?? 0) as num).compareTo((a['score'] ?? 0) as num));

//       final List<Map<String, dynamic>> critical = [];
//       final List<Map<String, dynamic>> inactive = [];

//       for (var ledger in allDebtors) {
//         final balance = (ledger['closingBalance'] ?? 0).toDouble();
//         final daysSincePayment = ledger['daysSincePayment'] as int?;
        
//         final snoozeUntil = ledger['snoozeUntil'] as Timestamp?;
//         final followUpDate = ledger['followUpDate'] as Timestamp?;
//         final now = DateTime.now();

//         if (snoozeUntil != null && snoozeUntil.toDate().isAfter(now)) continue;
//         if (followUpDate != null && followUpDate.toDate().isAfter(now)) continue;

//         if (balance >= _highValueThreshold && (daysSincePayment == null || daysSincePayment >= 15)) {
//           critical.add(ledger);
//         } else if (daysSincePayment == null || daysSincePayment >= 10) {
//           inactive.add(ledger);
//         }
//       }

//       setState(() {
//         _criticalLedgers = critical;
//         _inactiveLedgers = inactive;
//         _isLoading = false;
//       });
//     } catch (e) {
//       debugPrint('Error loading pending dues: $e');
//       setState(() => _isLoading = false);
//     }
//   }

//   String _formatDays(int? days) {
//     if (days == null) return 'No payments yet';
//     return '$days days';
//   }

//   Widget _buildLedgerCard(Map<String, dynamic> ledger, bool isCritical) {
//     final balance = _amountFormatter.format((ledger['closingBalance'] ?? 0).toDouble());
//     final score = ((ledger['score'] ?? 0) as num).toDouble().toStringAsFixed(1);
//     final daysStr = _formatDays(ledger['daysSincePayment'] as int?);
    
//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//         side: BorderSide(
//           color: isCritical ? Colors.red.withValues(alpha: 0.3) : Colors.orange.withValues(alpha: 0.3),
//           width: 1,
//         ),
//       ),
//       elevation: 0,
//       color: Theme.of(context).cardColor,
//       child: InkWell(
//         borderRadius: BorderRadius.circular(12),
//         onTap: () async {
//           await Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (_) => AccountLedger(
//                 ledgerId: ledger['id'],
//                 ledgerName: ledger['name'] ?? '',
//                 openingBalance: (ledger['openingBalance'] ?? 0).toDouble(),
//               ),
//             ),
//           );
//           _loadDues(); // Refresh on return in case of action
//         },
//         child: Padding(
//           padding: const EdgeInsets.all(16.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Expanded(
//                     child: Text(
//                       ledger['name'] ?? 'Unknown Ledger',
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ),
//                   Text(
//                     '₹$balance',
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.bold,
//                       color: isCritical ? Colors.red : Colors.orange.shade700,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 8),
//               Row(
//                 children: [
//                   Icon(Iconsax.clock, size: 14, color: Colors.grey.shade600),
//                   const SizedBox(width: 4),
//                   Text(
//                     daysStr,
//                     style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
//                   ),
//                   const Spacer(),
//                   Container(
//                     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                     decoration: BoxDecoration(
//                       color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: Text(
//                       'Score: $score',
//                       style: TextStyle(
//                         fontSize: 12,
//                         fontWeight: FontWeight.bold,
//                         color: Theme.of(context).primaryColor,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Pending Dues'),
//         centerTitle: true,
//         actions: [
//           IconButton(
//             icon: const Icon(Iconsax.refresh),
//             onPressed: _loadDues,
//           ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : RefreshIndicator(
//               onRefresh: _loadDues,
//               child: (_criticalLedgers.isEmpty && _inactiveLedgers.isEmpty)
//                   ? ListView(
//                       children: const [
//                         SizedBox(height: 100),
//                         Center(
//                           child: Text(
//                             'All caught up!\\nNo pending dues need attention.',
//                             textAlign: TextAlign.center,
//                             style: TextStyle(fontSize: 16, color: Colors.grey),
//                           ),
//                         ),
//                       ],
//                     )
//                   : ListView(
//                       physics: const AlwaysScrollableScrollPhysics(),
//                       children: [
//                         if (_criticalLedgers.isNotEmpty) ...[
//                           const Padding(
//                             padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
//                             child: Text(
//                               'Critical Attention Required',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.red,
//                               ),
//                             ),
//                           ),
//                           ..._criticalLedgers.map((l) => _buildLedgerCard(l, true)).toList(),
//                         ],
//                         if (_inactiveLedgers.isNotEmpty) ...[
//                           const Padding(
//                             padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
//                             child: Text(
//                               'Inactive Ledgers',
//                               style: TextStyle(
//                                 fontSize: 14,
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.orange,
//                               ),
//                             ),
//                           ),
//                           ..._inactiveLedgers.map((l) => _buildLedgerCard(l, false)).toList(),
//                         ],
//                         const SizedBox(height: 32),
//                       ],
//                     ),
//             ),
//     );
//   }
// }
