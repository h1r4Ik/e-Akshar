import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

class AccountBook extends StatefulWidget {
  final void Function(String, String, double)? onLedgerTap;
  const AccountBook({super.key, this.onLedgerTap});

  @override
  State<AccountBook> createState() => _AccountBookState();
}

class LastTransactionInfo {
  final double amount;
  final bool isCredit;

  const LastTransactionInfo({
    required this.amount,
    required this.isCredit,
  });
}

class _AccountBookState extends State<AccountBook> {
  final _firestore = FirebaseFirestore.instance;
  String _ledgerSearchQuery = '';
  String _selectedGroupFilter = 'All';
  bool _sortAscending = false;
  bool _sortDescending = true;
  TextEditingController ledgerSearchController = TextEditingController();
  late FocusNode _ledgerSearchFocusNode;
  bool _showLedgerSearch = false;
  Timer? _debounceTimer;
  final formatter = NumberFormat('#,##,##0.00', 'en_IN');

  final List<String> _groupFilters = [
    'All',
    'Sundry Creditors',
    'Sundry Debtors',
  ];

  @override
  void initState() {
    super.initState();
    _ledgerSearchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    ledgerSearchController.dispose();
    _ledgerSearchFocusNode.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot> _getLedgersStream() {
    // Return ledgers without server-side ordering; we'll sort client-side by name A→Z
    return _firestore.collection('ledgers').snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: _showLedgerSearch
            ? TextField(
                controller: ledgerSearchController,
                focusNode: _ledgerSearchFocusNode,
                autofocus: true,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                decoration: InputDecoration(
                  hintText: 'Search a Ledger...',
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onChanged: (value) {
                  if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
                  _debounceTimer = Timer(const Duration(milliseconds: 300), () {
                    if (mounted) setState(() => _ledgerSearchQuery = value.toLowerCase());
                  });
                },
              )
            : Text(
                'Account Book',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
              ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: Theme.of(context).appBarTheme.iconTheme,
        actions: [
          IconButton(
            icon: Icon(
              _showLedgerSearch ? Icons.close : Icons.search,
              color: Theme.of(context).iconTheme.color,
            ),
            onPressed: () {
              final willShow = !_showLedgerSearch;
              _showLedgerSearch && _ledgerSearchQuery.isNotEmpty?
  setState(() {
                  ledgerSearchController.clear();
                  _ledgerSearchQuery = '';
                })
                :
              setState(() => _showLedgerSearch = willShow);
              
              if (!willShow) {
                ledgerSearchController.clear();
                _ledgerSearchQuery = '';
              }
              if (willShow) {
                WidgetsBinding.instance.addPostFrameCallback((_) => _ledgerSearchFocusNode.requestFocus());
              } else {
                _ledgerSearchFocusNode.unfocus();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildLedgersStreamWidget()),
      
        ],
      ),
    );
  }

  Widget _buildSortTile({
    String label = '',
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.onSurface
                : const Color.fromARGB(255, 67, 67, 67),
            width: 1,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Theme.of(context).iconTheme.color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: selected
                    ? Theme.of(context).textTheme.bodySmall?.color
                    : Theme.of(context).textTheme.bodySmall?.color?.withAlpha(160),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset("assets/portf_emp.png", height: 200, width: 200),
          const SizedBox(height: 16),
          Text(
            'No Ledgers yet. Create a ledger to view their accounts',
            style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).textTheme.bodySmall?.color),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLedgersList() {
    return _buildLedgersStreamWidget();
  }

 
  Widget _buildLedgersStreamWidget() {
    return StreamBuilder<QuerySnapshot>(
      stream: _getLedgersStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: JumpingDots(
              color:
                  Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey,
              numberOfDots: 4,
              innerPadding: 4,
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState();
        }

        final allLedgers = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return {
            ...data,
            'docId': doc.id,
            'createdAt': data['createdAt'] as Timestamp?,
          };
        }).toList();

        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _decorateLedgersWithClosingBalance(allLedgers),
          builder: (context, balanceSnapshot) {
            if (balanceSnapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: JumpingDots(
                  color:
                      Theme.of(context).secondaryHeaderColor ?? Colors.grey,
                  numberOfDots: 4,
                  innerPadding: 4,
                ),
              );
            }

            final ledgersWithBalance = balanceSnapshot.data ?? const [];

            final dynamicGroupFilters = <String>{'All'};
            for (final ledger in ledgersWithBalance) {
              final parentFolder = (ledger['parentFolder'] ?? '').toString().trim();
              if (parentFolder.isNotEmpty) {
                dynamicGroupFilters.add(parentFolder);
              }
            }
            final groupFilters = dynamicGroupFilters.toList()
              ..sort((a, b) {
                if (a == 'All') return -1;
                if (b == 'All') return 1;
                return a.toLowerCase().compareTo(b.toLowerCase());
              });

            if (!groupFilters.contains(_selectedGroupFilter)) {
              _selectedGroupFilter = 'All';
            }

            final filteredLedgers = ledgersWithBalance.where((ledger) {
              final name = (ledger['name'] ?? '').toString().toLowerCase();
              final city = (ledger['city'] ?? '').toString().toLowerCase();
              final parentFolder = (ledger['parentFolder'] ?? '').toString().toLowerCase();

              final matchesSearch = _ledgerSearchQuery.isEmpty ||
                  name.contains(_ledgerSearchQuery) ||
                  city.contains(_ledgerSearchQuery) ||
                  parentFolder.contains(_ledgerSearchQuery);

              final matchesGroup = _selectedGroupFilter == 'All' ||
                  parentFolder == _selectedGroupFilter.toLowerCase();

              return matchesSearch && matchesGroup;
            }).toList();

            filteredLedgers.sort((a, b) {
              final balanceA = (a['closingBalance'] as double?) ?? 0.0;
              final balanceB = (b['closingBalance'] as double?) ?? 0.0;
              final compare = balanceA.compareTo(balanceB);
              return _sortAscending ? compare : _sortDescending ? -compare : 0;
            });

            if (filteredLedgers.isEmpty) {
              return Center(
                child: Text(
                  _ledgerSearchQuery.isNotEmpty
                      ? 'No ledgers match "$_ledgerSearchQuery"'
                      : 'No ledgers found for $_selectedGroupFilter',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              );
            }

            return Stack(

              children: [
                 ListView.builder(
                  padding: const EdgeInsets.only(top: 60),
                    itemCount: filteredLedgers.length,
                    itemBuilder: (context, index) {
                      final ledger = filteredLedgers[index];
                      return _buildLedgerDetailsCard(ledger);
                    },
                  ),
                 Positioned(
              
                  top: 0,
                  right:0,
                   left: 0,
                  child:    
                    ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
               child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 15),
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                   
                    
                  ),
                 
                  
                 
                         
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...groupFilters.map((group) {
                          final isSelected = _selectedGroupFilter == group;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedGroupFilter = group;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  border: Border.all(
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.onSurface
                                        : const Color.fromARGB(255, 67, 67, 67),
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  group,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: isSelected
                                        ? Theme.of(context).textTheme.bodySmall?.color
                                        : Theme.of(context).textTheme.bodySmall?.color?.withAlpha(160),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                          Container(
                              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 7),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                border: Border.all(
                                  color:  const Color.fromARGB(255, 67, 67, 67),
                                    
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _sortAscending = !_sortAscending;
                                        _sortDescending = false;
                                      });
                                    },

                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5),
                                      decoration: BoxDecoration(
                                      border: Border(right: BorderSide(color: const Color.fromARGB(255, 67, 67, 67), width: 1)
                                      ),),
                                      child: Icon(Icons.arrow_upward, size: 14, color: Theme.of(context).iconTheme.color?.withAlpha(_sortAscending ? 255 :_sortDescending? 100 :100)),
                                    ), ),

                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _sortDescending = !_sortDescending;
                                        _sortAscending = false;
                                      });
                                    },

                                  child:Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5),
                                    child: Icon(Icons.arrow_downward, size: 14, color: Theme.of(context).iconTheme.color?.withAlpha(_sortDescending ? 255 :_sortAscending? 100 :100))),
                                  ),
                                ],
                              ),
                            ),
                          
                      ],
                    ),
                  ),
                ),
                ),
                  ),
                  
                 
                
                
              ],
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _decorateLedgersWithClosingBalance(
    List<Map<String, dynamic>> ledgers,
  ) async {
    final decorated = <Map<String, dynamic>>[];

    for (final ledger in ledgers) {
      final safeName = (ledger['name'] ?? 'Unknown').toString();
      final openingBalance =
          double.tryParse(ledger['openingBalance']?.toString() ?? '0') ?? 0.0;
      final closingBalance = await _calculateClosingBalance(
        ledgerName: safeName,
        openingBalance: openingBalance,
      );

      decorated.add({
        ...ledger,
        'closingBalance': closingBalance,
      });
    }

    return decorated;
  }

  Widget _buildLedgerDetailsCard(Map<String, dynamic> ledger) {
    final name = ledger['name'] ?? 'Unknown';
    final city = ledger['city'] ?? '';
    final contact = ledger['contact'] ?? '';
    final openingBalance = (ledger['openingBalance'] ?? 0.0).toDouble();
    final safeId = ledger['docId']?.toString() ?? '';
    final safeName = name ?? 'Unknown';
    final safeOpeningBalance =
        double.tryParse(ledger['openingBalance']?.toString() ?? '0') ?? 0.0;

    void openLedger({LedgerAutoAction? autoAction}) {
      widget.onLedgerTap?.call(safeId, safeName, safeOpeningBalance);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AccountLedger(
            ledgerId: safeId,
            ledgerName: safeName,
            openingBalance: safeOpeningBalance,
            autoAction: autoAction,
          ),
        ),
      );
    }

    Future<void> dialContact() async {
      final phoneNumber = contact.toString().trim();
      if (phoneNumber.isEmpty) return;

      final uri = Uri.parse('tel:$phoneNumber');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    }

    return Column(
      children: [
     
          SizedBox(
            width: double.infinity,
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.9,
                child: Container(
                  height: 1,
                  color:Theme.of( context).dividerColor.withAlpha(50),
                ),
              ),
            ),
          ),
        Dismissible(
      key: ValueKey('ledger_${ledger['docId'] ?? name}_$openingBalance'),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 30),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor.withAlpha(200),
          borderRadius: BorderRadius.circular(0),
        ),
        child: Icon(Iconsax.send_1, color: Theme.of(context).iconTheme.color?.withAlpha(200)),
      ),
      secondaryBackground: 
      Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 30),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor.withAlpha(200),
          borderRadius: BorderRadius.circular(0),
        ),
        child: Icon(Iconsax.printer, color: Theme.of(context).iconTheme.color?.withAlpha(200)),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          openLedger(autoAction: LedgerAutoAction.sharePdf);
        } else if (direction == DismissDirection.endToStart) {
          openLedger(autoAction: LedgerAutoAction.printPreview);
        }
        return false;
      },
      child: GestureDetector(
        onTap: () => openLedger(),
        child: Container(
          decoration: BoxDecoration(
          
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 16,
                              color: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.color,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      'Balance',
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(fontSize: 14),
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                   Text(
                                      city, 
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (contact.toString().trim().isNotEmpty)

                                  const SizedBox(width: 5),
                                  if (contact.toString().trim().isNotEmpty)
                                  GestureDetector(
                                    onTap: dialContact,
                                    child:  Icon(Iconsax.call, size: 13, color: Theme.of(context).textTheme.bodySmall?.color),
                                  ),    
                                      
                                    ],
                                  
                                  ),
                                ),
                             ],
                            ),
                          ),
                        ],
                      ),
                    ),
                     FutureBuilder<double>(
                      future: _calculateClosingBalance(
                        ledgerName: safeName,
                        openingBalance: safeOpeningBalance,
                      ),
                      builder: (context, snapshot) {
                        final closingBalance =
                            snapshot.data ?? safeOpeningBalance;
                        return Text(
                          '₹ ${formatter.format(closingBalance)}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontSize: 16,
                                color: Theme.of(context).textTheme.bodySmall?.color,
                              ),
                        );
                      },
                    ),
                  
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                   Text(
                                      'Last updated: ${ledger['createdAt'] != null ? DateFormat('dd/MM, hh:mm a').format((ledger['createdAt'] as Timestamp).toDate().toLocal()) : 'N/A'}', 
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                   ],
                                  
                                  ),
                                ),
                             ],
                            ),
                          ),
                        ],
                      ),
                    ),
                       FutureBuilder<LastTransactionInfo>(
                      future: _calculateLastTransactionAmount(
                        ledgerName: safeName,
                      ),
                      builder: (context, snapshot) {
                        final lastTransaction = snapshot.data ??
                            const LastTransactionInfo(amount: 0.0, isCredit: true);
                        final sign = lastTransaction.isCredit ? '+' : '-';
                        return Text(
                          '$sign ${formatter.format(lastTransaction.amount)}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontSize: 12,
                                color: lastTransaction.isCredit
                                    ? Colors.green
                                    : Colors.red,
                              ),
                        );
                      },
                    ),
                  ],
                ),
             
              ],
            ),
          ),
        ),
      ),
    ),
      ],
    );
  }

  Future<double> _calculateClosingBalance({
    required String ledgerName,
    required double openingBalance,
  }) async {
    try {
      final results = await Future.wait([
        _firestore
            .collection('bills')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _firestore
            .collection('receipts')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _firestore
            .collection('purchases')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _firestore
            .collection('payments')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
      ]);

      double balance = openingBalance;

      for (final doc in results[0].docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Sales';
        final amount = double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        final isDebit = voucherType == 'Sales' || voucherType == 'Debit Note';
        balance += isDebit ? amount : 0.0;
        balance -= isDebit ? 0.0 : amount;
      }

      for (final doc in results[1].docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Receipt';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final isCredit = voucherType == 'Receipt';
        balance += isCredit ? 0.0 : amount;
        balance -= isCredit ? amount : 0.0;
      }

      for (final doc in results[2].docs) {
        final data = doc.data();
        final amount = double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        balance -= amount;
      }

      for (final doc in results[3].docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        balance += amount;
      }

      return balance;
    } catch (_) {
      return openingBalance;
    }
  }

  Future<LastTransactionInfo> _calculateLastTransactionAmount({
    required String ledgerName,
  }) async {
    try {
      final results = await Future.wait([
        _firestore
            .collection('bills')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _firestore
            .collection('receipts')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _firestore
            .collection('purchases')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _firestore
            .collection('payments')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
      ]);

      Map<String, dynamic>? latestTransaction;
      DateTime latestDate = DateTime.fromMillisecondsSinceEpoch(0);

      DateTime extractDate(Map<String, dynamic> data) {
        final createdAt = data['createdAt'];
        if (createdAt is Timestamp) return createdAt.toDate();
        final dateValue = data['date'];
        if (dateValue is Timestamp) return dateValue.toDate();
        if (dateValue is String) return DateTime.tryParse(dateValue) ?? latestDate;
        return latestDate;
      }

      void inspectDocs(QuerySnapshot snapshot) {
        for (final doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final currentDate = extractDate(data);
          if (currentDate.isAfter(latestDate)) {
            latestDate = currentDate;
            latestTransaction = data;
          }
        }
      }

      inspectDocs(results[0]);
      inspectDocs(results[1]);
      inspectDocs(results[2]);
      inspectDocs(results[3]);

      if (latestTransaction == null) {
        return const LastTransactionInfo(amount: 0.0, isCredit: true);
      }

      final voucherType = latestTransaction!['voucherType']?.toString() ?? '';
      final isCredit = _isCreditVoucherType(voucherType);
      if (latestTransaction!.containsKey('grandTotal')) {
        return LastTransactionInfo(
          amount: double.tryParse(
                  latestTransaction!['grandTotal']?.toString() ?? '0') ??
              0.0,
          isCredit: isCredit,
        );
      }
      if (latestTransaction!.containsKey('amount')) {
        return LastTransactionInfo(
          amount: (latestTransaction!['amount'] as num?)?.toDouble() ?? 0.0,
          isCredit: isCredit,
        );
      }
      return const LastTransactionInfo(amount: 0.0, isCredit: true);
    } catch (_) {
      return const LastTransactionInfo(amount: 0.0, isCredit: true);
    }
  }
  bool _isCreditVoucherType(String voucherType) {
    switch (voucherType.trim().toLowerCase()) {
      case 'receipt':
      case 'purchase':
      case 'credit note':
      case 'purchase return':
        return true;
      case 'sales':
      case 'payment':
      case 'debit note':
      case 'sales return':
        return false;
      default:
        return true;
    }
  }
}
