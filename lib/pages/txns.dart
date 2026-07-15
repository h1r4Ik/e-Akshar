import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';

class Transactions extends StatefulWidget {
  const Transactions({super.key});

  @override
  State<Transactions> createState() => _Transactionstate();
}

class _Transactionstate extends State<Transactions> {
  final Set<String> _activeTypes = {'Bill', 'Receipt', 'Purchase', 'Payment'};
  bool _groupByClient = false;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
   static const String _defaultAccountId = 'akshar_depo';
   String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

 @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accountId = context.watch<AccountProvider>().activeAccountId;
    if (_accountId != accountId) {
      setState(() {
        _accountId = accountId;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesSearch(Map<String, dynamic> t) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return true;

    final date = t['date'] as DateTime?;
    final dateText = date == null ? '' : DateFormat('dd/MM/yyyy').format(date);

    final debit = (t['debit'] as num?) ?? 0;
    final credit = (t['credit'] as num?) ?? 0;
    final amount = debit > 0 ? debit : credit;

    final haystack = <String>[
      t['client']?.toString() ?? '',
      t['type']?.toString() ?? '',
      t['description']?.toString() ?? '',
      t['id']?.toString() ?? '',
      dateText,
      amount.toString(),
      amount.toStringAsFixed(2),
    ].join(' ').toLowerCase();

    return haystack.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search...',
                  border: InputBorder.none,
                  hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).hintColor),
                ),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color,fontSize: 17),
                onChanged: (v) => setState(() => _searchQuery = v),
              )
            : Text(
                "Transactions",
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
              ),
        actions: [
         
          IconButton(
            tooltip: _isSearching ? 'Close search' : 'Search',
            onPressed: () {
_isSearching && _searchQuery.isNotEmpty?
  setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                })
                :
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
            
            icon: Icon(_isSearching ? Icons.close : Icons.search),
          ),
        ],
      ),
      body: FutureBuilder<List<QuerySnapshot>>(
        future: Future.wait([
          _accountCollection('bills').orderBy('date').get(),
          _accountCollection('receipts').orderBy('date').get(),
          _accountCollection('purchases').orderBy('date').get(),
          _accountCollection('payments').orderBy('date').get(),
        ]),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return Center(
                child: JumpingDots(
              color: Theme.of(context).disabledColor,
              numberOfDots: 4,
              innerPadding: 4,
            ));
          }

          final billsSnapshot = snapshot.data![0];
          final receiptsSnapshot = snapshot.data![1];
          final purchasesSnapshot = snapshot.data![2];
          final paymentsSnapshot = snapshot.data![3];

          final transactions = <Map<String, dynamic>>[];

          // Get client names map for efficiency
          final clientNames = <String, String>{};

          for (var doc in billsSnapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final name = data['clientName'] ?? '';
            if (!clientNames.containsKey(name)) {
              // For now, we'll use gstin as name, but ideally fetch client name
              clientNames[name] = name;
            }
            DateTime date;
            try {
              date = DateFormat('dd/MM/yyyy').parse(data['date'] ?? '');
            } catch (e) {
              date = DateTime.now();
            }
            transactions.add({
              'id': doc.id,
              'client': name,
              'type': 'Bill',
              'date': date,
              'debit': double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0.0,
              'credit': 0.0,
              'description': 'Bill - ${data['billNo'] ?? ''}',
            });
          }

          for (var doc in receiptsSnapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final name = data['clientName'] ?? '';
            if (!clientNames.containsKey(name)) {
              clientNames[name] = name;
            }
            DateTime date;
            if (data['date'] is Timestamp) {
              date = (data['date'] as Timestamp).toDate();
            } else if (data['date'] is String) {
              try {
                date = DateFormat('dd/MM/yyyy').parse(data['date']);
              } catch (e) {
                date = DateTime.now();
              }
            } else {
              date = DateTime.now();
            }
            transactions.add({
              'id': doc.id,
              'client': name,
              'type': 'Receipt',
              'date': date,
              'debit': 0.0,
              'credit': double.tryParse(data['amount']?.toString() ?? '0') ?? 0.0,
              'description': 'Receipt - ${data['receiptNo'] ?? ''}',
            });
          }

          // Purchases (treated like bills/debits)
          for (var doc in purchasesSnapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final name = data['clientName'] ?? data['party'] ?? '';
            if (!clientNames.containsKey(name)) clientNames[name] = name;
            DateTime date;
            if (data['date'] is Timestamp) {
              date = (data['date'] as Timestamp).toDate();
            } else if (data['date'] is String) {
              try {
                date = DateFormat('dd/MM/yyyy').parse(data['date']);
              } catch (e) {
                date = DateTime.now();
              }
            } else {
              date = DateTime.now();
            }
            transactions.add({
              'id': doc.id,
              'client': name,
              'type': 'Purchase',
              'date': date,
              'debit': double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0.0,
              'credit': 0.0,
              'description': 'Purchase - ${data['purchaseNo'] ?? data['billNo'] ?? ''}',
            });
          }

          // Payments (treated like receipts/credits)
          for (var doc in paymentsSnapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final name = data['clientName'] ?? data['party'] ?? '';
            if (!clientNames.containsKey(name)) clientNames[name] = name;
            DateTime date;
            if (data['date'] is Timestamp) {
              date = (data['date'] as Timestamp).toDate();
            } else if (data['date'] is String) {
              try {
                date = DateFormat('dd/MM/yyyy').parse(data['date']);
              } catch (e) {
                date = DateTime.now();
              }
            } else {
              date = DateTime.now();
            }
            transactions.add({
              'id': doc.id,
              'client': name,
              'type': 'Payment',
              'date': date,
              'debit': 0.0,
              'credit': double.tryParse(data['amount']?.toString() ?? '0') ?? 0.0,
              'description': 'Payment - ${data['paymentNo'] ?? data['receiptNo'] ?? ''}',
            });
          }

         transactions.sort((a, b) =>
    (b['date'] as DateTime).compareTo(a['date'] as DateTime));

          // apply type filters
          final filtered = transactions
              .where((t) => _activeTypes.contains(t['type'] as String))
              .where(_matchesSearch)
              .toList();

          return Column(
            children: [
              // Filters row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 0.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: ['All','Bill', 'Receipt', 'Purchase', 'Payment']
                            .map((t) => FilterChip(
                                  label: Text(t, style: Theme.of(context).textTheme.bodySmall),
                                  backgroundColor: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
                                  selected: 
                                  _activeTypes.contains(t),
                                  selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                                  
                                  showCheckmark: false,
                                  onSelected: (v) {
                                    setState(() {
                                      if (v) {
                                        _activeTypes.add(t);
                                      } else {
                                        _activeTypes.remove(t);
                                      }
                                    });
                                  },
                                ))
                            .toList(),
                      ),
                    ),
                   
                  ],
                ),
              ),

              if (filtered.isEmpty) ...[
                Expanded(
                  child: Column(
                    
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Iconsax.receipt, size: 64, color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6)),
                      const SizedBox(height: 16),
                      Text(
                        'No transactions found',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).disabledColor, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ] else if (_groupByClient) ...[
                // grouped by client
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(top: 0),
                    children: () {
                      final byClient = <String, List<Map<String, dynamic>>>{};
                      for (var t in filtered) {
                        final key = (t['client'] as String).isNotEmpty ? t['client'] as String : 'Unknown';
                        byClient.putIfAbsent(key, () => []).add(t);
                      }
                      final entries = byClient.entries.toList()
                        ..sort((a, b) => a.key.compareTo(b.key));

                      return entries.map((entry) {
                        final client = entry.key;
                        final items = entry.value..sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
                        return ExpansionTile(
                          title: Text(client, style: Theme.of(context).textTheme.titleMedium),
                          children: items.map((transaction) {
                            final isDebit = (transaction['debit'] as num) > 0;
                            final amount = isDebit ? transaction['debit'] as num : transaction['credit'] as num;
                            final amountText = '₹${(amount).toStringAsFixed(2)}';
                            return ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              title: Text(transaction['description'], style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
                              subtitle: Text(DateFormat('dd/MM/yyyy').format(transaction['date'] as DateTime)),
                              trailing: Text(amountText, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                            );
                          }).toList(),
                        );
                      }).toList();
                    }(),
                  ),
                ),
              ] else
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.only(top: 0),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final transaction = filtered[index];
                      final isDebit = transaction['debit'] > 0;
                      final color =
                         Theme.of(context).scaffoldBackgroundColor; // Could customize based on type
                      final borderColor =Theme.of(context).secondaryHeaderColor  ;
                      final amountColor = Theme.of(context).textTheme.bodySmall?.color;
                        final amount = isDebit
                          ? transaction['debit']
                          : transaction['credit'];
                      final amountText = '₹${amount.toStringAsFixed(2)}';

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
                      Container(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 0, vertical: 0),
                        decoration: BoxDecoration(
                          color: color,
                          // border: Border(
                          //   bottom: BorderSide(
                          //   color: borderColor,
                          //   width: 0.5,
                          //   ),
                          // ),
                         
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          title: Text(
                            transaction['description'],
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${transaction['client']} - ${transaction['type']}",
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              Text(DateFormat('dd/MM/yyyy')
                                  .format(transaction['date'])),
                            ],
                          ),
                          trailing: Text(
                            amountText,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: amountColor,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          onTap: () {
                            // Could add navigation to client or bill details
                          },
                        ),
                      ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
  
