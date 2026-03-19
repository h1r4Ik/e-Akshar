// ignore_for_file: unused_element, unused_local_variable
import 'package:e_akshar/widget/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:flutter/services.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:e_akshar/pages/accountledger.dart';

class AccountBook extends StatefulWidget {
  final void Function(String, String, double)? onLedgerTap;

  const AccountBook({super.key,this.onLedgerTap});

  @override
  State<AccountBook> createState() => _AccountBookState();
}

class _AccountBookState extends State<AccountBook> {
  final _firestore = FirebaseFirestore.instance;
  String _selectedLedgerId = '';
  String _selectedLedgerName = '';
  String _ledgerSearchQuery = '';
  late TextEditingController _ledgerSearchController;
  late FocusNode _ledgerSearchFocusNode;

  @override
  void initState() {
    super.initState();
    _ledgerSearchController = TextEditingController();
    _ledgerSearchFocusNode = FocusNode();
    
  }

  @override
  void dispose() {
    _ledgerSearchController.dispose();
    _ledgerSearchFocusNode.dispose();
    super.dispose();
  }

  void _clearLedgerSearch() {
    setState(() {
      _ledgerSearchQuery = '';
      _ledgerSearchController.clear();
    });
  }

  void _toggleSearch() {
    setState(() {
  

        _ledgerSearchFocusNode.requestFocus();
      
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFf9fdff),
      appBar: AppBar(
        title: Text(
          'Account Book',
          style: AppWidget.boldTextFieldStyle(),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color.fromARGB(255, 51, 51, 51)),
        actions: [
         
        ],
      ),
      body: _buildLedgersList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset("assets/portf_emp.png", height: 200, width: 200),
          const SizedBox(height: 16),
          const Text(
            'No Ledgers yet. Create a ledger to view their accounts',
            style: TextStyle(fontSize: 16, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Stream<List<QuerySnapshot>> _getCombinedLedgersStream() {
    return Stream.periodic(const Duration(milliseconds: 500)).asyncMap((_) async {
      final results = await Future.wait([
        _firestore.collection('ledgers').orderBy('createdAt', descending: true).get(),
      ]);
      return results;
    });
  }

  Widget _buildLedgersList() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: StreamBuilder<List<QuerySnapshot>>(
        stream: _getCombinedLedgersStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
              child: JumpingDots(
                color: Colors.grey,
                numberOfDots: 4,
                innerPadding: 4,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final allLedgers = <Map<String, dynamic>>[];
          for (var querySnapshot in snapshot.data!) {
            for (var doc in querySnapshot.docs) {
              final data = doc.data() as Map<String, dynamic>;
              allLedgers.add({
                ...data,
                'docId': doc.id,
                'createdAt': data['createdAt'] as Timestamp?,
              });
            }
          }

          if (allLedgers.isEmpty) return _buildEmptyState();

          allLedgers.sort((a, b) {
            final dateA = a['createdAt'] as Timestamp?;
            final dateB = b['createdAt'] as Timestamp?;
            if (dateA == null || dateB == null) return 0;
            return dateB.compareTo(dateA);
          });

          var filtered = allLedgers;
          if (_ledgerSearchQuery.isNotEmpty) {
            filtered = filtered.where((ledger) {
              final city = (ledger['city'] ?? '').toString().toLowerCase();
              final clientName = (ledger['name'] ?? '').toString().toLowerCase();
              return city.contains(_ledgerSearchQuery.toLowerCase()) ||
                  clientName.contains(_ledgerSearchQuery.toLowerCase());
            }).toList();
          }

          if (filtered.isEmpty) {
            return Center(
              child: Text(
                'No ledgers match your search',
                style: TextStyle(color: Colors.grey[600]),
              ),
            );
          }

          return Column(
            children: [
              // Search field
             
                Container(
                  margin: const EdgeInsets.only(bottom: 20, top: 5),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color.fromARGB(255, 96, 96, 96), width: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: TextField(
                    controller: _ledgerSearchController,
                    focusNode: _ledgerSearchFocusNode,
                    decoration: InputDecoration(
                      hintText: 'Search a ledger...',
                      prefixIcon: const Icon(Icons.search, color: Color.fromARGB(255, 13, 13, 16)),
                      suffixIcon: _ledgerSearchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.grey),
                              onPressed: _clearLedgerSearch,
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _ledgerSearchQuery = value;
                      });
                    },
                  ),
                ),
              // List of ledgers
              Expanded(
                child: ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final ledger = filtered[index];
                    return _buildLedgerDetailsCard(ledger);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLedgerDetailsCard(Map<String, dynamic> ledger) {
    final name = ledger['name'] ?? 'Unknown';
    final city = ledger['city'] ?? '';
    final gstin = ledger['gstin'] ?? '';
    final contact = ledger['contact'] ?? '';
    final openingBalance = (ledger['openingBalance'] ?? 0.0).toDouble();

   return GestureDetector(
  onTap: () {
    // Safe extraction
    final safeId = ledger['docId']?.toString() ?? '';
    final safeName = name ?? 'Unknown';
    final safeBalance = double.tryParse(ledger['openingBalance']?.toString() ?? '0') ?? 0.0;
    
    setState(() {
      _selectedLedgerId = safeId;
      _selectedLedgerName = safeName;
    });
    
    // ✅ CALLBACK (for MobileAccountPage)
    widget.onLedgerTap?.call(safeId, safeName, safeBalance);
    
    // ✅ NAVIGATION (always navigate)
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AccountLedger(
          ledgerId: safeId,
          ledgerName: safeName,
          openingBalance: safeBalance,
        ),
      ),
    );
  },


      child:    Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(10), bottomRight: Radius.circular(10)),
        border: Border(
          top: const BorderSide(
            color: const Color.fromARGB(255, 86, 86, 86),
            width: 0.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.30),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppWidget.boldTextFieldStyle().copyWith(
                        fontSize: 16,
                        color:Color(0xFF1E3A5F),
                      ),
                    ),
                  
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          city,
                          style: AppWidget.boldTextFieldStyle().copyWith(
                            fontSize: 13,
                            color: const Color.fromARGB(255, 113, 113, 113),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
            if (contact.isNotEmpty) ...[
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'Contact',
                            style: AppWidget.boldTextFieldStyle().copyWith(
                              fontSize: 13,
                              color: const Color.fromARGB(255, 113, 113, 113)
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                            IconButton(
                            icon: const Icon(Icons.copy, size: 13, color: Colors.grey),
                            padding: EdgeInsets.zero,
                            color: const Color.fromARGB(255, 113, 113, 113),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: contact));
                                CustomSnackBar.show(
                                  context,
                                  message: 'Contact Copied to Clipboard',
                                  type: SnackBarType.success,
                                );
                            },
                          ),
                          Text(
                            contact,
                            style: AppWidget.boldTextFieldStyle().copyWith(
                              fontSize: 14,
                              color: const Color(0xFF1E3A5F),
                            ),
                          ),
                        
                        ],
                      ),
                    ],
                  ),
                ),
              ],
          
            ],
          ),
        ],
      ),
     ),
    );
  }
}
