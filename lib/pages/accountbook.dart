import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/pages/accountledger.dart';
import 'package:e_akshar/pages/ledger_desktop.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/shimmer_skeleton.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'package:e_akshar/utils/ledger_list_pdf_service.dart';
import 'package:flutter/services.dart';
import 'package:e_akshar/widget/snackbar.dart';

class AccountBook extends StatefulWidget {
  final void Function(String, String, double, {LedgerAutoAction? autoAction})?
      onLedgerTap;
  const AccountBook({super.key, this.onLedgerTap});

  @override
  State<AccountBook> createState() => _AccountBookState();
}

//Last Transaction Info fetch
class LastTransactionInfo {
  final double amount;
  final bool isCredit;
  final String lastTransactionDate;

  const LastTransactionInfo({
    required this.amount,
    required this.isCredit,
    required this.lastTransactionDate,
  });
}

class _AccountBookState extends State<AccountBook> {
  final _firestore = FirebaseFirestore.instance;
  String _ledgerSearchQuery = '';
  String _selectedGroupFilter = 'All';
  bool _sortBalance = true;
  bool _sortAscending = false;
  bool _sortDescending = true;
  Offset _tapPosition = Offset.zero;

  TextEditingController ledgerSearchController = TextEditingController();
  late FocusNode _ledgerSearchFocusNode;
  bool _showLedgerSearch = false;
  Timer? _debounceTimer;
  List<String> selectedLedgerIds = [];
  bool isSelectionMode = false;
  final Map<String, Map<String, dynamic>> _ledgerLookupById = {};
  
  final formatter = NumberFormat('#,##,##0.00', 'en_IN'); //Amount Formatter
  static const String _defaultAccountId = 'akshar_depo'; //Default Account
  String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

  Stream<QuerySnapshot>? _ledgersStream;
  Stream<List<QuerySnapshot>>? _voucherStreamsForLedger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accountId = context.watch<AccountProvider>().activeAccountId;
    if (_accountId != accountId || _ledgersStream == null) {
      _accountId = accountId;
      _ledgersStream =
          _accountCollection('ledgers').snapshots().asBroadcastStream();
      _voucherStreamsForLedger =
          _getVoucherStreamsForLedger(ledgerSearchController.text.trim());
      setState(() {});
    }
  }

  final List<String> _groupFilters = [
    'All',
    'Creditors',
    'Debtors',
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

  @override
  Widget build(BuildContext context) {
    return  PopScope(
        canPop: selectedLedgerIds.isEmpty,
        onPopInvoked: (didPop) {
          if (!didPop && selectedLedgerIds.isNotEmpty) {
            _clearLedgerSelection();
          }
        },
        child:
     Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: _showLedgerSearch
            ? TextField(
                controller: ledgerSearchController,
                focusNode: _ledgerSearchFocusNode,
                autofocus: true,
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface,fontSize: 18),
                decoration: InputDecoration(
                  hintText: 'Search a Ledger...',
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onChanged: (value) {
                  if (_debounceTimer?.isActive ?? false)
                    _debounceTimer!.cancel();
                  _debounceTimer =
                      Timer(const Duration(milliseconds: 1000), () {
                    if (mounted)
                      setState(() => _ledgerSearchQuery = value.toLowerCase());
                  });
                },
              )
            : Text(
                'Account Book',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).textTheme.bodySmall?.color),
              ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: Theme.of(context).appBarTheme.iconTheme,
        actions: [
          if (selectedLedgerIds.isNotEmpty)
                IconButton(
                  icon: Icon(Iconsax.send_1,
                      color: Theme.of(context).iconTheme.color),
                  tooltip: 'Share',
                  onPressed: () => _handleAppBarLedgerAction('share'),
                ),
           if (selectedLedgerIds.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.close,
                      color: Theme.of(context).iconTheme.color),
                  tooltip: 'Clear selection',
                  onPressed: _clearLedgerSelection,
                ),
          if(selectedLedgerIds.isEmpty)
          IconButton(
            icon: Icon(
              Iconsax.printer,
              color: Theme.of(context).iconTheme.color,
            ),
            onPressed: () async {
              if (_decoratedLedgersFuture == null) return;
              final ledgers = await _decoratedLedgersFuture;
              if (ledgers == null || ledgers.isEmpty) return;

              // Filter
              final filtered = ledgers.where((ledger) {
                final name = (ledger['name'] ?? '').toString().toLowerCase();
                final city = (ledger['city'] ?? '').toString().toLowerCase();
                final parentFolder =
                    (ledger['parentFolder'] ?? '').toString().toLowerCase();

                final matchesSearch = _ledgerSearchQuery.isEmpty ||
                    name.contains(_ledgerSearchQuery) ||
                    city.contains(_ledgerSearchQuery) ||
                    parentFolder.contains(_ledgerSearchQuery);

                final matchesGroup = _selectedGroupFilter == 'All' ||
                    parentFolder == _selectedGroupFilter.toLowerCase();

                return matchesSearch && matchesGroup;
              }).toList();

              // Sort
              filtered.sort((a, b) {
                final balanceA = (a['closingBalance'] as double?) ?? 0.0;
                final balanceB = (b['closingBalance'] as double?) ?? 0.0;
                final compare = balanceA.compareTo(balanceB);
                return _sortAscending
                    ? compare
                    : _sortDescending
                        ? -compare
                        : 0;
              });

              // Load active account name and logo bytes
              final accountProvider = Provider.of<AccountProvider>(context, listen: false);
              final accountData = accountProvider.activeAccountData;
              final accountName = accountData?['name']?.toString() ??
                  accountData?['displayName']?.toString() ??
                  'e-Akshar';

              Uint8List? logoBytes;
            
              final voucherLogoAsset = (
                                       accountData?['logoAsset'] ?? 
                                       '').toString();

              try {
                if (voucherLogoAsset.isNotEmpty) {
                  final data = await rootBundle.load(voucherLogoAsset);
                  logoBytes = data.buffer.asUint8List();
                }
              } catch (e) {
                debugPrint('Error loading account logo: $e');
              }

              // Generate and Print
              await LedgerListPdfService.generateAndPrintPdf(
                ledgers: filtered,
                activeGroup: _selectedGroupFilter,
                searchQuery: _ledgerSearchQuery,
                accountName: accountName,
                logoBytes: logoBytes,
              );
            },
          ),
          if(selectedLedgerIds.isEmpty)
          
          IconButton(
            icon: Icon(
              _showLedgerSearch ? Icons.close : Icons.search,
              color: Theme.of(context).iconTheme.color,
            ),
            onPressed: () {
              final willShow = !_showLedgerSearch;
              _showLedgerSearch && _ledgerSearchQuery.isNotEmpty
                  ? setState(() {
                      ledgerSearchController.clear();
                      _ledgerSearchQuery = '';
                    })
                  : setState(() => _showLedgerSearch = willShow);

              if (!willShow) {
                ledgerSearchController.clear();
                _ledgerSearchQuery = '';
              }
              if (willShow) {
                WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _ledgerSearchFocusNode.requestFocus());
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
    ));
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

  QuerySnapshot? _lastSnapshot;
  Future<List<Map<String, dynamic>>>? _decoratedLedgersFuture;

  Widget _buildLedgersStreamWidget() {
    final ScrollController localScrollController = ScrollController();
    return StreamBuilder<QuerySnapshot>(
      stream: _ledgersStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ListView.builder(
            padding: const EdgeInsets.only(top: 30),
            controller: localScrollController,
            itemCount: 8,
            itemBuilder: (context, index) {
              return ShimmerAccountCard();
            },
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState();
        }

        if (_lastSnapshot != snapshot.data) {
          _lastSnapshot = snapshot.data;
          final currentDocs = snapshot.data!.docs;
          final allLedgers = currentDocs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              ...data,
              'docId': doc.id,
              'createdAt': data['createdAt'] as Timestamp?,
            };
          }).toList();
          _decoratedLedgersFuture =
              _decorateLedgersWithClosingBalance(allLedgers);
        }

        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _decoratedLedgersFuture,
          builder: (context, balanceSnapshot) {
            if (balanceSnapshot.connectionState == ConnectionState.waiting) {
              return ListView.builder(
                padding: const EdgeInsets.only(top: 30),
                controller: localScrollController,
                itemCount: 8,
                itemBuilder: (context, index) {
                  return ShimmerAccountCard();
                },
              );
            }

            final ledgersWithBalance = balanceSnapshot.data ?? const [];
            _syncLedgerLookup(ledgersWithBalance);

            final dynamicGroupFilters = <String>{'All'};
            for (final ledger in ledgersWithBalance) {
              final parentFolder =
                  (ledger['parentFolder'] ?? '').toString().trim();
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
            
            final displayFilters = groupFilters.map((filter) {
              if (filter == 'All') return 'All';
              if (filter.contains('Sundry')) {
                return filter.replaceAll('Sundry', '').trim();
              }
              return filter[0].toUpperCase() + filter.substring(1);
            }).toList();
            

            if (!groupFilters.contains(_selectedGroupFilter)) {
              _selectedGroupFilter = 'All';
            }

            final filteredLedgers = ledgersWithBalance.where((ledger) {
              final name = (ledger['name'] ?? '').toString().toLowerCase();
              final city = (ledger['city'] ?? '').toString().toLowerCase();
              final parentFolder =
                  (ledger['parentFolder'] ?? '').toString().toLowerCase();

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
              return _sortAscending
                  ? compare
                  : _sortDescending
                      ? -compare
                      : 0;
            });

            if (filteredLedgers.isEmpty &&
                snapshot.connectionState != ConnectionState.waiting &&
                !snapshot.hasData &&
                snapshot.data!.docs.isEmpty &&
                snapshot.connectionState != ConnectionState.active) {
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

            final isDesktop = MediaQuery.of(context).size.width > 800;
            final activeSelectedLedgerId = selectedLedgerIds.isNotEmpty ? selectedLedgerIds.last : null;

            if (isDesktop && activeSelectedLedgerId != null) {
              final selectedIndex = filteredLedgers.indexWhere(
                (l) => (l['docId']?.toString() ?? '') == activeSelectedLedgerId,
              );

              if (selectedIndex != -1) {
                final selectedLedger = filteredLedgers[selectedIndex];
                final otherLedgers = List<Map<String, dynamic>>.from(filteredLedgers)
                  ..removeAt(selectedIndex);

                return Stack(
                  children: [
                    Column(
                      children: [
                        const SizedBox(height: 60),
                        Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 6),
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withValues(alpha: 0.15),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.push_pin,
                                      size: 14,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'SELECTED LEDGER',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _buildLedgerDetailsCard(selectedLedger),
                            ],
                          ),
                        ),
                        const Divider(height: 1, thickness: 1),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.only(top: 0, bottom: 20),
                            itemCount: otherLedgers.length,
                            itemBuilder: (context, index) {
                              final ledger = otherLedgers[index];
                              return _buildLedgerDetailsCard(ledger);
                            },
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      left: 0,
                      child: ClipRRect(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 0, vertical: 15),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(0),
                              color: const Color.fromARGB(8, 192, 190, 190),
                              border: Border(
                                bottom: BorderSide(
                                  color: Theme.of(context).dividerColor.withAlpha(50),
                                  width: 2,
                                ),
                              ),
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    ...groupFilters.map((group) {
                                      final isSelected =
                                          _selectedGroupFilter == group;
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 8),
                                        child: GestureDetector(
                                          onTap: () {
                                            setState(() {
                                              _selectedGroupFilter = group;
                                            });
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 13, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: Theme.of(context).cardColor.withAlpha(100),
                                              border: Border.all(
                                                color: isSelected
                                                    ? (Theme.of(context)
                                                            .textTheme
                                                            .bodySmall
                                                            ?.color ??
                                                        Theme.of(context).colorScheme.onSurface)
                                                    : Theme.of(context).dividerColor.withAlpha(70),
                                                width: 1,
                                              ),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              displayFilters[groupFilters.indexOf(group)],
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: isSelected
                                                    ? Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.color
                                                    : Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.color
                                                        ?.withAlpha(160),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 0, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).cardColor,
                                        border: Border.all(
                                          color:
                                              const Color.fromARGB(255, 67, 67, 67),
                                          width: 1,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                if (_sortBalance) {
                                                  _sortAscending = false;
                                                  _sortDescending = true;
                                                } else {
                                                  _sortAscending = true;
                                                  _sortDescending = false;
                                                }
                                                _sortBalance = !_sortBalance;
                                              });
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 5),
                                              decoration: BoxDecoration(
                                                border: Border(
                                                    right: BorderSide(
                                                        color: const Color.fromARGB(
                                                            255, 67, 67, 67),
                                                        width: 1)),
                                              ),
                                              child: Row(
                                                children: [
                                                  Icon(Icons.arrow_upward,
                                                      size: 14,
                                                      color: Theme.of(context)
                                                          .iconTheme
                                                          .color
                                                          ?.withAlpha(_sortAscending
                                                              ? 255
                                                              : _sortDescending
                                                                  ? 100
                                                                  : 100)),
                                                  if (_sortAscending)
                                                    const SizedBox(width: 4),
                                                  if (_sortAscending)
                                                    Text(
                                                      'Balance',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall
                                                          ?.copyWith(fontSize: 14),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                if (_sortBalance) {
                                                  _sortAscending = false;
                                                  _sortDescending = true;
                                                } else {
                                                  _sortAscending = true;
                                                  _sortDescending = false;
                                                }
                                                _sortBalance = !_sortBalance;
                                              });
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                  horizontal: 8),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Icon(Icons.arrow_downward,
                                                      size: 14,
                                                      color: Theme.of(context)
                                                          .iconTheme
                                                          .color),
                                                ],
                                              ),
                                            ),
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
                      ),
                    ),
                  ],
                );
              }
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
                  right: 0,
                  left: 0,
                  child: ClipRRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 0, vertical: 15),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(0),
                        color: const Color.fromARGB(8, 192, 190, 190),
                        border: Border(
                          bottom: BorderSide(
                            color: Theme.of(context).dividerColor.withAlpha(50),
                            width: 2,
                          ),
                        ),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                ...groupFilters.map((group) {
                                  final isSelected =
                                      _selectedGroupFilter == group;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedGroupFilter = group;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 13, vertical: 6),
                                       decoration: BoxDecoration(
                            color: Theme.of(context).cardColor.withAlpha(100),
                            border: Border.all(
                              color: isSelected
                                  ? (Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.color ??
                                      Theme.of(context).colorScheme.onSurface)
                                  :Theme.of(context).dividerColor.withAlpha(70),
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                                        child: Text(
                                        displayFilters[groupFilters.indexOf(group)],
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: isSelected
                                                ? Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.color
                                                : Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.color
                                                    ?.withAlpha(160),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 0, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    border: Border.all(
                                      color:
                                          const Color.fromARGB(255, 67, 67, 67),
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            if (_sortBalance) {
                                              _sortAscending = false;
                                              _sortDescending = true;
                                            } else {
                                              _sortAscending = true;
                                              _sortDescending = false;
                                            }
                                            _sortBalance = !_sortBalance;
                                          });
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 5),
                                          decoration: BoxDecoration(
                                            border: Border(
                                                right: BorderSide(
                                                    color: const Color.fromARGB(
                                                        255, 67, 67, 67),
                                                    width: 1)),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.arrow_upward,
                                                  size: 14,
                                                  color: Theme.of(context)
                                                      .iconTheme
                                                      .color
                                                      ?.withAlpha(_sortAscending
                                                          ? 255
                                                          : _sortDescending
                                                              ? 100
                                                              : 100)),
                                              if (_sortAscending)
                                                const SizedBox(width: 4),
                                              if (_sortAscending)
                                                Text(
                                                  'Balance',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(fontSize: 14),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () {
                                          setState(() {
                                            if (_sortBalance) {
                                              _sortAscending = false;
                                              _sortDescending = true;
                                            } else {
                                              _sortAscending = true;
                                              _sortDescending = false;
                                            }
                                            _sortBalance = !_sortBalance;
                                             
                                          });
                                        },
                                        child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8),
                                            child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Icon(Icons.arrow_downward,
                                                      size: 14,
                                                      color: Theme.of(context)
                                                          .iconTheme
                                                          .color
                                                          ?.withAlpha(
                                                              _sortDescending
                                                                  ? 255
                                                                  : _sortAscending
                                                                      ? 100
                                                                      : 100)),
                                                  if (_sortDescending)
                                                    const SizedBox(width: 4),
                                                  if (_sortDescending)
                                                    Text(
                                                      'Balance',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .bodySmall
                                                          ?.copyWith(
                                                              fontSize: 14),
                                                    ),
                                                ])),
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
    final decorated = await Future.wait(ledgers.map((ledger) async {
      final safeName = (ledger['name'] ?? 'Unknown').toString();
      final openingBalance =
          double.tryParse(ledger['openingBalance']?.toString() ?? '0') ?? 0.0;

      final results = await Future.wait([
        _accountCollection('bills')
            .where('clientName', isEqualTo: safeName)
            .get(),
        _accountCollection('receipts')
            .where('clientName', isEqualTo: safeName)
            .get(),
        _accountCollection('purchases')
            .where('clientName', isEqualTo: safeName)
            .get(),
        _accountCollection('payments')
            .where('clientName', isEqualTo: safeName)
            .get(),
        _accountCollection('credit_notes')
            .where('clientName', isEqualTo: safeName)
            .get(),
        _accountCollection('debit_notes')
            .where('clientName', isEqualTo: safeName)
            .get(),
      ]);

      final parentFolder = (ledger['parentFolder'] ?? '').toString();
      final isCreditor = parentFolder.toLowerCase().contains('creditor');
      double balance = isCreditor ? -openingBalance : openingBalance;

      for (final doc in results[0].docs) {
        final data = doc.data();
        final voucherType = data['voucherType']?.toString() ?? 'Sales';
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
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
        final amount =
            double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        balance -= amount;
      }
      for (final doc in results[3].docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        balance += amount;
      }
      for (final doc in results[4].docs) {
        final data = doc.data();
        final amount = double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        balance -= amount;
      }
      for (final doc in results[5].docs) {
        final data = doc.data();
        final amount = double.tryParse(data['grandTotal']?.toString() ?? '0') ?? 0;
        balance += amount;
      }

      Map<String, dynamic>? latestTransaction;
      DateTime latestDate = DateTime.fromMillisecondsSinceEpoch(0);

      DateTime extractDate(Map<String, dynamic> data) {
        final createdAt = data['createdAt'];
        if (createdAt is Timestamp) return createdAt.toDate();
        final dateValue = data['date'];
        if (dateValue is Timestamp) return dateValue.toDate();
        if (dateValue is String)
          return DateTime.tryParse(dateValue) ?? latestDate;
        return latestDate;
      }

      void inspectDocs(Iterable<QueryDocumentSnapshot<Object?>> docs) {
        for (final doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final currentDate = extractDate(data);
          if (currentDate.isAfter(latestDate)) {
            latestDate = currentDate;
            latestTransaction = data;
          }
        }
      }

      inspectDocs(results[0].docs);
      inspectDocs(results[1].docs);
      inspectDocs(results[2].docs);
      inspectDocs(results[3].docs);
      inspectDocs(results[4].docs);
      inspectDocs(results[5].docs);

      double lastAmount = 0.0;
      bool isCredit = true;

      if (latestTransaction != null) {
        final voucherType = latestTransaction?['voucherType']?.toString() ?? '';
        isCredit = _isCreditVoucherType(voucherType);
        if (latestTransaction!.containsKey('grandTotal')) {
          lastAmount = double.tryParse(
                  latestTransaction!['grandTotal']?.toString() ?? '0') ??
              0.0;
        } else if (latestTransaction!.containsKey('amount')) {
          lastAmount =
              (latestTransaction!['amount'] as num?)?.toDouble() ?? 0.0;
        }
      }

      final lastTransactionInfo = LastTransactionInfo(
          amount: lastAmount,
          isCredit: isCredit,
          lastTransactionDate:
              latestDate != DateTime.fromMillisecondsSinceEpoch(0)
                  ? DateFormat('dd MMM, hh:mm a').format(latestDate.toLocal())
                  : 'No transactions');

      return {
        ...ledger,
        'closingBalance': balance,
        'lastTransaction': lastTransactionInfo,
      };
    }));

    return decorated;
  }

  Widget _buildLedgerDetailsCard(Map<String, dynamic> ledger) {
    final name = ledger['name'] ?? 'Unknown';
    final city = ledger['city'] ?? '';
    final cityDisplay = city.toString().toLowerCase().capitalize()?? '';
    final contact = ledger['contact'] ?? '';
    final openingBalance = (ledger['openingBalance'] ?? 0.0).toDouble();
    final safeId = ledger['docId']?.toString() ?? '';
    final safeName = name ?? 'Unknown';
    final safeOpeningBalance =
        double.tryParse(ledger['openingBalance']?.toString() ?? '0') ?? 0.0;
    final isCardSelected = selectedLedgerIds.contains(ledger['docId']?.toString() ?? '');

    void openLedger({LedgerAutoAction? autoAction}) {
      if (widget.onLedgerTap != null) {
        widget.onLedgerTap!
            .call(safeId, safeName, safeOpeningBalance, autoAction: autoAction);
        return;
      }
      final bool isMobileLocal = MediaQuery.of(context).size.width < 600;
      isMobileLocal
          ? Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AccountLedger(
                  ledgerId: safeId,
                  ledgerName: safeName,
                  openingBalance: safeOpeningBalance,
                  autoAction: autoAction,
                ),
              ),
            )
          : Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LedgerDesktopScreen(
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
                color: Theme.of(context).dividerColor.withAlpha(50),
              ),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => openLedger(),
          onTapDown: (details) {
            _tapPosition = details.globalPosition;
          },
          onLongPress: () {
            if (ledger['docId']?.toString().isNotEmpty == true) {
                _selectLedger(ledger['docId']?.toString() ?? '');
              } else {
                CustomSnackBar.show(
                  context,
                  message: 'Cannot show menu: missing document id',
                  type: SnackBarType.warning,
                );
              } },
          onSecondaryTap: () {
            if (ledger['docId']?.toString().isNotEmpty == true) {
              _selectLedger(ledger['docId']?.toString() ?? '');
            } else {
              CustomSnackBar.show(
                context,
                message: 'Cannot show menu: missing document id',
                type: SnackBarType.warning,
              );
            }
          },
          onSecondaryTapDown: (details) {
            _tapPosition = details.globalPosition;
            if (ledger['docId']?.toString().isNotEmpty == true) {
              _selectLedger(ledger['docId']?.toString() ?? '');
            }
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            decoration: BoxDecoration(
               color: isCardSelected
              ? Theme.of(context).colorScheme.secondary.withAlpha(40)
              : Theme.of(context).scaffoldBackgroundColor,
         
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
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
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
                                              ?.copyWith(fontSize: 14),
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
                      Builder(
                        builder: (context) {
                          final bal = (ledger['closingBalance'] as num?)?.toDouble() ?? safeOpeningBalance;
                          final suffix = bal < 0 ? ' Cr' : (bal > 0 ? ' Dr' : '');
                          return Text(
                            '₹ ${formatter.format(bal.abs())}$suffix',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 17,
                                  color: Theme.of(context).textTheme.bodySmall?.color,
                                ),
                          );
                        }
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
                                        Builder(
                                          builder: (context) {
                                            final lastTransaction = ledger[
                                                        'lastTransaction']
                                                    as LastTransactionInfo? ??
                                                const LastTransactionInfo(
                                                    amount: 0.0,
                                                    isCredit: true,
                                                    lastTransactionDate:
                                                        'No transactions');
                                            final sign =
                                                lastTransaction.isCredit
                                                    ? '+'
                                                    : '-';
                                            return Text(
                                              'Updated on ${lastTransaction.lastTransactionDate}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(fontSize: 13),
                                              overflow: TextOverflow.ellipsis,
                                            );
                                          },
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
                      Builder(
                        builder: (context) {
                          final lastTransaction = ledger['lastTransaction']
                                  as LastTransactionInfo? ??
                              const LastTransactionInfo(
                                  amount: 0.0,
                                  isCredit: true,
                                  lastTransactionDate: 'No transactions');
                          final sign = lastTransaction.isCredit ? '+' : '-';
                          return Text(
                            'Last: $sign ${formatter.format(lastTransaction.amount)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontSize: 14,
                                  fontFamily: 'mono',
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
      ],
    );
  }



  Map<String, dynamic>? _getSelectedLedger() {
    for (final docId in selectedLedgerIds.reversed) {
      final ledger = _ledgerLookupById[docId];
      if (ledger != null) {
        return ledger;
      }
    }
    return null;
  }

  void _clearLedgerSelection() {
    setState(() {
      selectedLedgerIds.clear();
      isSelectionMode = false;
    });
  }

  void _selectLedger(String docId) {
    setState(() {
      selectedLedgerIds
        ..clear()
        ..add(docId);
      isSelectionMode = true;
    });
  }

  void _syncLedgerLookup(List<Map<String, dynamic>> ledgers) {
    _ledgerLookupById
      ..clear()
      ..addEntries(
        ledgers
            .where((ledger) => ledger['docId'] != null)
            .map((ledger) => MapEntry(ledger['docId'].toString(), ledger)),
      );
  }

  Future<void> _handleAppBarLedgerAction(String action) async {
    final selectedLedger = _getSelectedLedger();
    if (selectedLedger == null) {
      CustomSnackBar.show(
        context,
        message: 'Select a ledger first.',
        type: SnackBarType.warning,
      );
      return;
    }

    final docId = selectedLedger['docId']?.toString() ?? '';
        final safeId = docId;
    final safeName = selectedLedger['name']?.toString() ?? 'Unknown';
    final safeOpeningBalance =
        double.tryParse(selectedLedger['openingBalance']?.toString() ?? '0') ?? 0.0;
   
    switch (action) {
      case 'share':
         if (widget.onLedgerTap != null) {
          widget.onLedgerTap!.call(safeId, safeName, safeOpeningBalance,
              autoAction: LedgerAutoAction.sharePdf);
        } else {
          final bool isMobileLocal = MediaQuery.of(context).size.width < 600;
          isMobileLocal
              ? Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AccountLedger(
                      ledgerId: safeId,
                      ledgerName: safeName,
                      openingBalance: safeOpeningBalance,
                      autoAction: LedgerAutoAction.sharePdf,
                    ),
                  ),
                )
              : Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LedgerDesktopScreen(
                      ledgerId: safeId,
                      ledgerName: safeName,
                      openingBalance: safeOpeningBalance,
                      autoAction: LedgerAutoAction.sharePdf,
                    ),
                  ),
                );
        
        _clearLedgerSelection();
        break;
   }
  }}


  Stream<List<QuerySnapshot>> _getVoucherStreamsForLedger(String ledgerName) {
    return Stream.periodic(const Duration(milliseconds: 500))
        .asyncMap((_) async {
      final results = await Future.wait([
        _accountCollection('bills')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _accountCollection('receipts')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _accountCollection('purchases')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _accountCollection('payments')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _accountCollection('credit_notes')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
        _accountCollection('debit_notes')
            .where('clientName', isEqualTo: ledgerName)
            .get(),
      ]);
      return results;
    });
  }

  bool _isCreditVoucherType(String voucherType) {
    switch (voucherType.trim().toLowerCase()) {
      case 'receipt':
      case 'sales':
      case 'debit note':
      case 'purchase return':
        return true; // Positive impact (Money/Value In)
      case 'payment':
      case 'purchase':
      case 'credit note':
      case 'sales return':
        return false; // Negative impact (Money/Value Out)
      default:
        return true;
    }
  }
}

extension StringExtensions on String {
  
  String capitalize() {
    if (this.isEmpty || this.length == 1) {
    return this;
  }
    return "${this[0].toUpperCase()}${this.substring(1)}";
  }
}
