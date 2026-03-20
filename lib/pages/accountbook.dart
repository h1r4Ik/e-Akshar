// ignore_for_file: unused_element, unused_local_variable
import 'dart:async';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:flutter/services.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:jumping_dot/jumping_dot.dart';

class AccountBook extends StatefulWidget {
  final void Function(String, String, double)? onLedgerTap;
  const AccountBook({super.key, this.onLedgerTap});

  @override
  State<AccountBook> createState() => _AccountBookState();
}

class _AccountBookState extends State<AccountBook> {
  final _firestore = FirebaseFirestore.instance;
  String _selectedLedgerId = '';
  String _selectedLedgerName = '';
  String _ledgerSearchQuery = '';
  TextEditingController ledgerSearchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    ledgerSearchController.dispose();
    super.dispose();
  }

  void _clearLedgerSearch() {
    setState(() {
      _ledgerSearchQuery = '';
      ledgerSearchController.clear();
    });
  }

  Stream<QuerySnapshot> _getLedgersStream() {
    return _firestore
        .collection('ledgers')
        .orderBy('createdAt', descending: true)
        .snapshots();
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
        actions: [],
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

  Widget _buildLedgersList() {
    bool isMobile() => MediaQuery.of(context).size.width <= 600;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // ✅ Search bar - completely independent (like SingleGroup)
          _buildSearchBar(isMobile),
          // ✅ Stream - only rebuilds on Firestore changes (exact SingleGroup logic)
          Expanded(child: _buildLedgersStreamWidget(isMobile)),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool Function() isMobile) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20, top: 5),
      decoration: BoxDecoration(
        border: Border.all(color: const Color.fromARGB(255, 96, 96, 96), width: 0.5),
        borderRadius: isMobile() ? BorderRadius.circular(25) : BorderRadius.circular(8),
      ),
      child: TextField(
        controller: ledgerSearchController,
        decoration: InputDecoration(
          hintText: 'Search a Ledger...',
          suffixIcon: _ledgerSearchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: _clearLedgerSearch,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
        // ✅ Debounced + keeps focus perfectly (like SingleGroup)
        onChanged: (value) {
          if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
          _debounceTimer = Timer(const Duration(milliseconds: 300), () {
            if (mounted) {
              setState(() => _ledgerSearchQuery = value.toLowerCase());
            }
          });
        },
      ),
    );
  }

  Widget _buildLedgersStreamWidget(bool Function() isMobile) {
    return StreamBuilder<QuerySnapshot>(
      stream: _getLedgersStream(),
      builder: (context, snapshot) {
        // ✅ Exact SingleGroup logic - loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return  Center(
            child: JumpingDots(
              color: Colors.grey,
              numberOfDots: 4,
              innerPadding: 4,
            ),
          );
        }

        // ✅ Exact SingleGroup logic - empty state
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState();
        }

        // ✅ Convert snapshot to list (SingleGroup pattern)
        final allLedgers = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {
            ...data,
            'docId': doc.id,
            'createdAt': data['createdAt'] as Timestamp?,
          };
        }).toList();

        // ✅ Sort once (like SingleGroup)
        allLedgers.sort((a, b) {
          final dateA = a['createdAt'] as Timestamp?;
          final dateB = b['createdAt'] as Timestamp?;
          return dateB?.compareTo(dateA ?? Timestamp.now()) ?? 0;
        });

        // ✅ EXACT SingleGroup filtering logic - local filter on snapshot data
        final filteredLedgers = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['name'] ?? '').toString().toLowerCase();
          final city = (data['city'] ?? '').toString().toLowerCase();
          return name.contains(_ledgerSearchQuery) || city.contains(_ledgerSearchQuery);
        }).map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {
            ...data,
            'docId': doc.id,
            'createdAt': data['createdAt'] as Timestamp?,
          };
        }).toList();

        // ✅ SingleGroup empty filtered state
        if (_ledgerSearchQuery.isNotEmpty && filteredLedgers.isEmpty) {
          return Center(
            child: Text(
              'No ledgers match "$_ledgerSearchQuery"',
              style: TextStyle(color: Colors.grey[600]),
            ),
          );
        }

        // ✅ SingleGroup ListView.builder with filtered data
        return ListView.builder(
          itemCount: _ledgerSearchQuery.isEmpty ? allLedgers.length : filteredLedgers.length,
          itemBuilder: (context, index) {
            final ledger = _ledgerSearchQuery.isEmpty ? allLedgers[index] : filteredLedgers[index];
            return _buildLedgerDetailsCard(ledger);
          },
        );
      },
    );
  }

  Widget _buildLedgerDetailsCard(Map<String, dynamic> ledger) {
    final name = ledger['name'] ?? 'Unknown';
    final city = ledger['city'] ?? '';
    final gstin = ledger['gstin'] ?? '';
    final contact = ledger['contact'] ?? '';
    final openingBalance = (ledger['openingBalance'] ?? 0.0).toDouble();
  final bool isMobile =MediaQuery.of(context).size.width <= 600;
    return GestureDetector(
      onTap: () {
        final safeId = ledger['docId']?.toString() ?? '';
        final safeName = name ?? 'Unknown';
        final safeBalance = double.tryParse(ledger['openingBalance']?.toString() ?? '0') ?? 0.0;
        
        setState(() {
          _selectedLedgerId = safeId;
          _selectedLedgerName = safeName;
        });
        
        widget.onLedgerTap?.call(safeId, safeName, safeBalance);
        if(isMobile){
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AccountLedger(
              ledgerId: safeId,
              ledgerName: safeName,
              openingBalance: safeBalance,
            ),
          ),
        );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(10),
            bottomRight: Radius.circular(10),
          ),
          border: const Border(
            top: BorderSide(color: Color.fromARGB(255, 86, 86, 86), width: 0.5),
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
                          color: const Color(0xFF1E3A5F),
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
                                color: const Color.fromARGB(255, 113, 113, 113),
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
