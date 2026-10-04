import 'package:e_akshar/pages/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';

class SingleLedgerScreen extends StatefulWidget {
  final bool startWithAdd;
  final String? initialLedgerId;
  final RightPaneMode? initialRightPaneMode;
  const SingleLedgerScreen({
    super.key,
    this.startWithAdd = false,
    this.initialLedgerId,
    this.initialRightPaneMode,
  });

  @override
  State<SingleLedgerScreen> createState() => _SingleLedgerScreenState();
}

enum RightPaneMode {
  empty,
  details,
  add,
  edit,
}

class _SingleLedgerScreenState extends State<SingleLedgerScreen> {
  String? selectedLedgerId;
  String? _loadedLedgerId; // Track which ledger data was loaded
  bool _isLoadingLedgerData = false; // Prevent multiple concurrent loads
  RightPaneMode rightPaneMode = RightPaneMode.empty;
  Map<String, dynamic>? _loadedLedgerData;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  Stream<QuerySnapshot>? _ledgersStream;
  bool _showLedgerSearch = false;
  late FocusNode _searchFocusNode;
  static const String _defaultAccountId = 'akshar_depo';

  String _accountId = _defaultAccountId;
  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance.collection('accounts').doc(_accountId);
  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }

  // Form controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController billFormatController = TextEditingController();
  final TextEditingController pinController = TextEditingController();
  final TextEditingController panItNoController = TextEditingController();
  final TextEditingController salesTaxNoController = TextEditingController();
  final TextEditingController bankAcNoController = TextEditingController();
  final TextEditingController openingBalanceController =
      TextEditingController();
  final TextEditingController parentFolderController = TextEditingController();
  final TextEditingController msmeController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController emailController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accountId = context.watch<AccountProvider>().activeAccountId;
    if (_accountId != accountId || _ledgersStream == null) {
      _accountId = accountId;
      _ledgersStream = _accountCollection('ledgers').snapshots();
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _searchFocusNode = FocusNode();
    if (widget.startWithAdd) {
      setState(() {
        rightPaneMode = RightPaneMode.add;
      });
    } else if (widget.initialLedgerId != null) {
      setState(() {
        selectedLedgerId = widget.initialLedgerId;
        rightPaneMode = widget.initialRightPaneMode ?? RightPaneMode.details;
      });
    }
  }

  void _loadLedgerData(String ledgerId) async {
    if (_loadedLedgerId == ledgerId) return; // Already loaded
    if (_isLoadingLedgerData) return; // Prevent concurrent loads

    _isLoadingLedgerData = true;
    try {
      final doc = await _accountCollection('ledgers').doc(ledgerId).get();

      if (doc.exists && mounted) {
        final data = doc.data()!;
        _loadedLedgerData = Map<String, dynamic>.from(data);
        nameController.text = data['name'] ?? '';
        parentFolderController.text = data['parentFolder'] ?? '';
        addressController.text = data['address'] ?? '';
        cityController.text = data['city'] ?? '';
        stateController.text = data['state'] ?? '';
        billFormatController.text = (data['billFormat']?.toString() ?? '1');
        pinController.text = data['pin'] ?? '';
        panItNoController.text = data['panItNo'] ?? '';
        salesTaxNoController.text = data['salesTaxNo'] ?? '';
        bankAcNoController.text = data['bankAcNo'] ?? '';
        openingBalanceController.text =
            (data['openingBalance']?.toString() ?? '0');
        msmeController.text = data['msme'] ?? '';
        contactController.text = data['contact'] ?? '';
        emailController.text = data['email'] ?? '';

        setState(() {
          _loadedLedgerId = ledgerId;
          _isLoadingLedgerData = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading ledger: $e');
      _isLoadingLedgerData = false;
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    searchController.dispose();
    nameController.dispose();
    addressController.dispose();
    cityController.dispose();
    stateController.dispose();
    billFormatController.dispose();
    pinController.dispose();
    panItNoController.dispose();
    salesTaxNoController.dispose();
    bankAcNoController.dispose();
    openingBalanceController.dispose();
    parentFolderController.dispose();
    msmeController.dispose();
    contactController.dispose();
    emailController.dispose();
    super.dispose();
  }

  MapEntry<String, String> _changedLedgerField(
      Map<String, dynamic> before, Map<String, dynamic> after) {
    final trackedFields = <MapEntry<String, String>>[
      const MapEntry('name', 'Name'),
      const MapEntry('parentFolder', 'Parent folder'),
      const MapEntry('address', 'Address'),
      const MapEntry('city', 'City'),
      const MapEntry('state', 'State'),
      const MapEntry('pin', 'PIN'),
      const MapEntry('panItNo', 'PAN / IT No.'),
      const MapEntry('salesTaxNo', 'GSTIN'),
      const MapEntry('bankAcNo', 'Bank A/c No.'),
      const MapEntry('openingBalance', 'Opening balance'),
      const MapEntry('msme', 'MSME Reg. No.'),
      const MapEntry('contact', 'Contact number'),
      const MapEntry('email', 'Email'),
      const MapEntry('billFormat', 'Format'),
    ];

    for (final entry in trackedFields) {
      final beforeValue = before[entry.key]?.toString().trim() ?? '';
      final afterValue = after[entry.key]?.toString().trim() ?? '';
      if (beforeValue != afterValue) {
        return MapEntry(entry.value, afterValue);
      }
    }

    return const MapEntry('Details', '');
  }

  Widget _buildRightPaneContent() {
    isMobile() {
      return MediaQuery.of(context).size.width <= 800;
    }

    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        _emptyState();
        return Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          padding: isMobile()
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
          child: _buildLedgerForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedLedgerId == null) return _emptyState();
        //  FIXED: Load data once, not every rebuild

        return Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          padding: isMobile()
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
          child: _buildLedgerForm(isEdit: true),
        );
      case RightPaneMode.details:
        if (selectedLedgerId == null) return _emptyState();
        return StreamBuilder<DocumentSnapshot>(
          stream:
              _accountCollection('ledgers').doc(selectedLedgerId).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                  child: JumpingDots(
                color: Theme.of(context).secondaryHeaderColor,
                numberOfDots: 4,
                innerPadding: 4,
              ));
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _emptyState();
            }
            final ledger = snapshot.data!.data() as Map<String, dynamic>;
            return SingleChildScrollView(
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                padding: isMobile()
                    ? const EdgeInsets.symmetric(horizontal: 0, vertical: 10)
                    : const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isMobile())
                      Text(
                        'Ledger Details',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: 'Roboto'),
                      ),
                    if (!isMobile()) const SizedBox(height: 20),
                    _buildDetailRow('Name', ledger['name'] ?? 'N/A'),
                    _buildDetailRow(
                        'Parent Folder', ledger['parentFolder'] ?? 'None'),
                    _buildDetailRow('Address', ledger['address'] ?? ''),
                    _buildDetailRow('City', ledger['city'] ?? ''),
                    _buildDetailRow('PIN', ledger['pin'] ?? ''),
                    _buildDetailRow('State', ledger['state'] ?? ''),
                    if (ledger['parentFolder'] == 'Sundry Creditors')
                      _buildDetailRow(
                          'Format', (ledger['billFormat']?.toString() ?? '1')),
                    _buildDetailRow('PAN / IT No.', ledger['panItNo'] ?? ''),
                    _buildDetailRow('GSTIN.', ledger['salesTaxNo'] ?? ''),
                    _buildDetailRow('Bank A/c No.', ledger['bankAcNo'] ?? ''),
                    _buildDetailRow('Opening Balance',
                        (ledger['openingBalance']?.toString() ?? '0')),
                    _buildDetailRow('Contact', ledger['contact'] ?? ''),
                    _buildDetailRow('Email', ledger['email'] ?? ''),
                    _buildDetailRow(
                        'Created',
                        ledger['createdAt'] != null
                            ? ledger['createdAt'].toDate().toString()
                            : 'N/A'),
                  ],
                ),
              ),
            );
          },
        );
    }
  }

  Widget _buildDetailRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              color: Theme.of(context).secondaryHeaderColor, width: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).textTheme.bodySmall?.color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerForm({required bool isEdit}) {
    if (isEdit &&
        selectedLedgerId != null &&
        _loadedLedgerId != selectedLedgerId &&
        !_isLoadingLedgerData) {
      // Load data only if we're in edit mode and haven't loaded this ledger yet
      _loadLedgerData(selectedLedgerId!);
    }

    return StatefulBuilder(builder: (context, setState) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEdit ? 'Edit Ledger' : 'Add New Ledger',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).textTheme.bodySmall?.color)),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            StreamBuilder<QuerySnapshot>(
              stream: _accountCollection('groups').snapshots(),
              builder: (context, snapshot) {
                final groups = snapshot.data?.docs ?? [];
                final groupNames =
                    [''] + groups.map((doc) => doc['name'] as String).toList();

                //  FIX: Ensure the selected value exists in items list
                // If selectedParentFolder is not in items, set it to ''

                return DropdownButtonFormField<String>(
                  initialValue: parentFolderController.text.isEmpty
                      ? ''
                      : parentFolderController.text, //  Use the validated value
                  decoration: const InputDecoration(
                    labelText: 'Parent Folder (from groups)',
                    border: OutlineInputBorder(),
                  ),
                  items: groupNames
                      .map(
                        (name) => DropdownMenuItem<String>(
                          value: name,
                          child: Text(
                            name.isEmpty ? 'None (Root Level)' : name,
                            style: TextStyle(
                                fontSize: 16,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    parentFolderController.text = value ?? '';
                  },
                );
              },
            ),
            const SizedBox(height: 15),
            TextField(
              controller: addressController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'Address',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: cityController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'City',
                border: OutlineInputBorder(),
              ),
              maxLines: 1,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: pinController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'PIN',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: stateController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'State',
                border: OutlineInputBorder(),
              ),
            ),
            if (parentFolderController.text == 'Sundry Creditors')
              const SizedBox(height: 15),
            if (parentFolderController.text == 'Sundry Creditors')
              TextField(
                controller: billFormatController,
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface),
                decoration: const InputDecoration(
                  labelText: 'Format (For Sundry Creditors Only)',
                  border: OutlineInputBorder(),
                ),
              ),
            const SizedBox(height: 15),
            TextField(
              controller: panItNoController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'PAN / IT No.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: salesTaxNoController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'GSTIN.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: bankAcNoController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'Bank A/c No.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: openingBalanceController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'Opening Balance',
                border: OutlineInputBorder(),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: msmeController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'MSME Reg. No.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: contactController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'Contact',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: emailController,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
      );
    });
  }

  void clearFormFields() {
    nameController.clear();
    addressController.clear();
    cityController.clear();
    stateController.clear();
    billFormatController.clear();
    pinController.clear();
    panItNoController.clear();
    salesTaxNoController.clear();
    bankAcNoController.clear();
    openingBalanceController.clear();
    parentFolderController.clear();
    msmeController.clear();
    contactController.clear();
    emailController.clear();
    _loadedLedgerId = null;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 800;
    bool isEdit = rightPaneMode == RightPaneMode.edit;
    bool isAdd = rightPaneMode == RightPaneMode.add;
    // Mobile: Show full screen detail view when editing/adding
    if (isMobile && rightPaneMode != RightPaneMode.empty) {
      return Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    rightPaneMode = RightPaneMode.empty;
                    selectedLedgerId = null;
                  });
                },
              ),
              title:  Text('Ledger Details',style: Theme.of(context).textTheme.titleLarge?.copyWith(fontFamily: 'Roboto',color: Theme.of(context).textTheme.bodySmall?.color),),
              backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            ),
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildRightPaneContent(),
              ),
            ),
          ),
          Positioned(
            top: 35,
            right: 10,
            child: SizedBox(
              height: 40,
              width: isEdit || isAdd ? 45 : 90,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Theme.of(context).secondaryHeaderColor, width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .scaffoldBackgroundColor
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: Theme.of(context)
                                  .scaffoldBackgroundColor
                                  .withValues(alpha: 0.2)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (isEdit || isAdd)
                              GestureDetector(
                                onTap: () => _saveLedger(
                                    nameController.text,
                                    parentFolderController.text,
                                    addressController.text,
                                    cityController.text,
                                    stateController.text,
                                    billFormatController.text,
                                    pinController.text,
                                    panItNoController.text,
                                    salesTaxNoController.text,
                                    bankAcNoController.text,
                                    openingBalanceController.text,
                                    msmeController.text,
                                    contactController.text,
                                    emailController.text,
                                    [],
                                    isEdit: isEdit),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Row(
                                    children: [
                                      Icon(Icons.save,
                                          size: 20,
                                          color: Theme.of(context)
                                              .iconTheme
                                              .color),
                                    ],
                                  ),
                                ),
                              ),
                            if (!isEdit && !isAdd)
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    rightPaneMode = RightPaneMode.edit;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      right: BorderSide(
                                        width: 1,
                                        color: Theme.of(context)
                                            .secondaryHeaderColor,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit,
                                          size: 20,
                                          color: Theme.of(context)
                                              .iconTheme
                                              .color),
                                    ],
                                  ),
                                ),
                              ),
                            if (!isEdit && !isAdd)
                              GestureDetector(
                                onTap: () => _deleteLedger(selectedLedgerId!),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete,
                                          size: 20,
                                          color: Theme.of(context)
                                              .iconTheme
                                              .color),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        Scaffold(
          body: Row(
            children: [
              // Left pane: ledger list
              Expanded(
                flex: 2,
                child:  Container(
                  decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                    border: isMobile?  Border():Border(
                      right: BorderSide(
                        color: Theme.of(context).dividerColor.withAlpha(100),
                        width: 2,
                      ),
                    ),
                  ), child: Column(
                    children: [
                      Container(
                     
                        padding: MediaQuery.of(context).size.width < 800
                            ? const EdgeInsets.only(top: 35, left: 5, right: 5)
                            : const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).appBarTheme.backgroundColor,
                          // border: Border(
                            
                          //   bottom: BorderSide(
                          //       color: Theme.of(context).secondaryHeaderColor,
                          //       width: 0.5),
                          // ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (MediaQuery.of(context).size.width < 800)
                              IconButton(
                                icon: const Icon(Icons.arrow_back),
                                onPressed: () {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) => const Home()));
                                },
                              ),
                            _showLedgerSearch
                                ? Expanded(
                                    child: TextField(
                                      controller: searchController,
                                      focusNode: _searchFocusNode,
                                      style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontSize: 17),
                                      onChanged: (value) {
                                        setState(() {
                                          searchQuery = value.toLowerCase();
                                        });
                                      },
                                      decoration: const InputDecoration(
                                        hintText: 'Search ledgers...',
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 8),
                                      ),
                                    ),
                                  )
                                : Text('Single Ledgers',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                            color: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.color)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: !_showLedgerSearch
                                      ? const Icon(Icons.search)
                                      : const Icon(Icons.close),
                                  onPressed: () {
                                    final willShow = !_showLedgerSearch;
                                    setState(() {
                                      _showLedgerSearch = willShow;
                                      if (!willShow) {
                                        searchController.clear();
                                        searchQuery = '';
                                      }
                                    });
                                    if (willShow) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                        _searchFocusNode.requestFocus();
                                      });
                                    } else {
                                      _searchFocusNode.unfocus();
                                    }
                                  },
                                ),
                                IconButton(
                                  onPressed: () {
                                    clearFormFields();
                                    setState(() {
                                      rightPaneMode = RightPaneMode.add;
                                      selectedLedgerId = null;
                                    });
                                  },
                                  icon: const Icon(
                                    Iconsax.add,
                                    size: 28,
                                  ),
                                  color: Theme.of(context).iconTheme.color,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: _ledgersStream,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return Center(
                                  child: JumpingDots(
                                color: Theme.of(context).secondaryHeaderColor,
                                numberOfDots: 4,
                                innerPadding: 4,
                              ));
                            }
                            if (!snapshot.hasData ||
                                snapshot.data!.docs.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Iconsax.profile_2user,
                                        size: 48,
                                        color:
                                            Theme.of(context).iconTheme.color),
                                    SizedBox(height: 16),
                                    Text('No ledgers found',
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .secondaryHeaderColor)),
                                  ],
                                ),
                              );
                            }
                            final filteredDocs =
                                snapshot.data!.docs.where((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final name =
                                  data['name']?.toString().toLowerCase() ?? '';

                              return name.contains(searchQuery);
                            }).toList();
          final totalLedgers = filteredDocs.length;
                          return Expanded(
                            child: Builder(
                              builder: (context) {
                                final isDesktop = !isMobile;
                                if (isDesktop && selectedLedgerId != null && selectedLedgerId!.isNotEmpty) {
                                  final selectedIndex = filteredDocs.indexWhere((doc) => doc.id == selectedLedgerId);
                                  if (selectedIndex != -1) {
                                    final selectedDoc = filteredDocs[selectedIndex];
                                    final otherDocs = List<QueryDocumentSnapshot>.from(filteredDocs)..removeAt(selectedIndex);

                                    Widget buildLedgerTile(QueryDocumentSnapshot doc, {required bool isSelected, bool isSticky = false}) {
                                      final data = doc.data() as Map<String, dynamic>;
                                      final String ledgerName = data['name'] ?? 'Unnamed Ledger';
                                      final String parentFolder = data['parentFolder'] ?? '';
                                      final String contact = data['contact'] ?? '';
                                      final String openingBalance = (data['openingBalance'] ?? 0).toString();

                                      return Container(
                                        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? Theme.of(context).secondaryHeaderColor.withAlpha(30)
                                              : null,
                                          border: isSticky
                                              ? Border(
                                                  bottom: BorderSide(
                                                    color: Theme.of(context).primaryColor.withAlpha(150),
                                                    width: 2,
                                                  ),
                                                )
                                              : Border(
                                                  bottom: BorderSide(
                                                    color: Theme.of(context).secondaryHeaderColor.withAlpha(150),
                                                    width: 1,
                                                  ),
                                                ),
                                        ),
                                        child: ListTile(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          title: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  ledgerName,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.normal,
                                                    fontSize: 17,
                                                    color: Theme.of(context).textTheme.bodySmall?.color,
                                                  ),
                                                ),
                                              ),
                                              if (openingBalance != '0' && openingBalance != '0.0')
                                                Material(
                                                  elevation: 2,
                                                  color: Colors.black,
                                                  borderRadius: BorderRadius.circular(10),
                                                  shadowColor: Colors.black,
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                                    decoration: BoxDecoration(
                                                      color: Theme.of(context).scaffoldBackgroundColor,
                                                      borderRadius: BorderRadius.circular(10),
                                                    ),
                                                    child: Text(
                                                      openingBalance,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          subtitle: Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  parentFolder.isNotEmpty ? parentFolder : 'No Parent',
                                                  style: TextStyle(
                                                    color: Theme.of(context).textTheme.bodyLarge?.color,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                if (contact.isNotEmpty) const SizedBox(width: 10),
                                                if (contact.isNotEmpty)
                                                  Text(
                                                    '|',
                                                    style: TextStyle(
                                                      color: Theme.of(context).textTheme.bodySmall?.color,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                if (contact.isNotEmpty) const SizedBox(width: 10),
                                                if (contact.isNotEmpty)
                                                  Expanded(
                                                    child: Text(
                                                      contact,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: Theme.of(context).textTheme.bodyLarge?.color,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          onTap: () {
                                            setState(() {
                                              selectedLedgerId = doc.id;
                                              rightPaneMode = RightPaneMode.details;
                                            });
                                          },
                                        ),
                                      );
                                    }

                                    return Column(
                                      children: [
                                        Container(
                                          margin: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context).cardColor,
                                            borderRadius: BorderRadius.circular(16),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.15),
                                                blurRadius: 6,
                                                offset: const Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                                ),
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
                                                        color: Theme.of(context).colorScheme.primary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              buildLedgerTile(selectedDoc, isSelected: true, isSticky: true),
                                            ],
                                          ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                                            decoration: BoxDecoration(
                                              color: Theme.of(context).cardColor.withAlpha(150),
                                              borderRadius: BorderRadius.circular(25),
                                            ),
                                            child: ListView.builder(
                                              padding: EdgeInsets.zero,
                                              itemCount: otherDocs.length,
                                              itemBuilder: (context, index) {
                                                final doc = otherDocs[index];
                                                return buildLedgerTile(doc, isSelected: false);
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }
                                }

                                return SingleChildScrollView(
                                  child: Container(
                                    margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).cardColor.withAlpha(150),
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                    child: ListView.builder(
                                      shrinkWrap: true,
                                      padding: EdgeInsets.zero,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: filteredDocs.length,
                                      itemBuilder: (context, index) {
                                        final doc = filteredDocs[index];
                                        final data = doc.data() as Map<String, dynamic>;

                                        final bool isLastItem = index == filteredDocs.length - 1;
                                        final bool isFirstItem = index == 0;
                                        final bool isSelected = selectedLedgerId == doc.id;

                                        final String ledgerName = data['name'] ?? 'Unnamed Ledger';
                                        final String parentFolder = data['parentFolder'] ?? '';
                                        final String contact = data['contact'] ?? '';
                                        final String openingBalance = (data['openingBalance'] ?? 0).toString();

                                        return Container(
                                          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
                                          decoration: BoxDecoration(
                                            color: isSelected ? Theme.of(context).secondaryHeaderColor.withAlpha(30) : null,
                                            borderRadius: isLastItem
                                                ? const BorderRadius.only(bottomLeft: Radius.circular(25), bottomRight: Radius.circular(25))
                                                : isFirstItem
                                                    ? const BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25))
                                                    : null,
                                            border: isLastItem
                                                ? null
                                                : Border(
                                                    bottom: BorderSide(
                                                      color: Theme.of(context).secondaryHeaderColor.withAlpha(150),
                                                      width: 1,
                                                    ),
                                                  ),
                                          ),
                                          child: ListTile(
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            title: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    ledgerName,
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.normal,
                                                      fontSize: 17,
                                                      color: Theme.of(context).textTheme.bodySmall?.color,
                                                    ),
                                                  ),
                                                ),
                                                if (openingBalance != '0' && openingBalance != '0.0')
                                                  Material(
                                                    elevation: 2,
                                                    color: Colors.black,
                                                    borderRadius: BorderRadius.circular(10),
                                                    shadowColor: Colors.black,
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                                      decoration: BoxDecoration(
                                                        color: Theme.of(context).scaffoldBackgroundColor,
                                                        borderRadius: BorderRadius.circular(10),
                                                      ),
                                                      child: Text(
                                                        openingBalance,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: Theme.of(context).textTheme.bodySmall?.color,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            subtitle: Padding(
                                              padding: const EdgeInsets.only(top: 4),
                                              child: Row(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    parentFolder.isNotEmpty ? parentFolder : 'No Parent',
                                                    style: TextStyle(
                                                      color: Theme.of(context).textTheme.bodyLarge?.color,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                  if (contact.isNotEmpty) const SizedBox(width: 10),
                                                  if (contact.isNotEmpty)
                                                    Text(
                                                      '|',
                                                      style: TextStyle(
                                                        color: Theme.of(context).textTheme.bodySmall?.color,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                  if (contact.isNotEmpty) const SizedBox(width: 10),
                                                  if (contact.isNotEmpty)
                                                    Expanded(
                                                      child: Text(
                                                        contact,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(
                                                          color: Theme.of(context).textTheme.bodyLarge?.color,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            onTap: () {
                                              setState(() {
                                                selectedLedgerId = doc.id;
                                                rightPaneMode = RightPaneMode.details;
                                              });
                                            },
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              ),
              // Right pane
              if (!isMobile)
                Expanded(
                  flex: 3,
                  child: _buildRightPaneContent(),
                ),
            ],
          ),
        ),
        if (selectedLedgerId != null || rightPaneMode == RightPaneMode.add)
          Positioned(
            top: 10,
            right: 20,
            child: SizedBox(
              height: 40,
              width: isEdit || isAdd ? 80 : 165,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color.fromARGB(255, 152, 152, 152),
                      width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: Colors.white.withValues(alpha: 0.2)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!isEdit && !isAdd)
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    rightPaneMode = RightPaneMode.edit;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 20),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      right: BorderSide(
                                        width: 1,
                                        color: Theme.of(context)
                                            .secondaryHeaderColor,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Text('Edit',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Theme.of(context).textTheme.bodySmall?.color,
                                          )),
                                    ],
                                  ),
                                ),
                              ),
                            if (isEdit || isAdd)
                              GestureDetector(
                                onTap: () => _saveLedger(
                                    nameController.text,
                                    parentFolderController.text,
                                    addressController.text,
                                    cityController.text,
                                    stateController.text,
                                    billFormatController.text,
                                    pinController.text,
                                    panItNoController.text,
                                    salesTaxNoController.text,
                                    bankAcNoController.text,
                                    openingBalanceController.text,
                                    msmeController.text,
                                    contactController.text,
                                    emailController.text,
                                    [],
                                    isEdit: isEdit),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 20),
                                  child: Row(
                                    children: [
                                      Text('Save',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Theme.of(context).textTheme.bodySmall?.color,
                                          )),
                                    ],
                                  ),
                                ),
                              ),
                            if (!isEdit && !isAdd)
                              GestureDetector(
                                onTap: () => _deleteLedger(selectedLedgerId!),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 20),
                                  child: Row(
                                    children: [
                                      Text('Delete',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: Theme.of(context)
                                                .textTheme.bodySmall?.color,
                                          )),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )),
                ),
              ),
            ),
          ),
      ],
    );
  }

  //  FIXED: Added groupPath computation
  Future<List<String>> _buildGroupPath(String parentGroupName) async {
    if (parentGroupName.isEmpty) return [];

    final q = await _accountCollection('groups')
        .where('name', isEqualTo: parentGroupName)
        .where('category', isEqualTo: 'multiple')
        .limit(1)
        .get();

    if (q.docs.isEmpty) return [parentGroupName];

    final doc = q.docs.first;
    final data = doc.data();
    final parentOfThis = data['parentGroup'] ?? '';

    if (parentOfThis.isEmpty) {
      return [parentGroupName];
    }

    final parentPath = await _buildGroupPath(parentOfThis);
    return [...parentPath, parentGroupName];
  }

  Future<void> _saveLedger(
      String name,
      String parentFolder,
      String address,
      String city,
      String state,
      String billFormat,
      String pin,
      String panItNo,
      String salesTaxNo,
      String bankAcNo,
      String openingBalance,
      String msme,
      String contact,
      String email,
      List<String> groupPath,
      {required bool isEdit}) async {
    if (name.trim().isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'Ledger name is required',
        type: SnackBarType.warning,
      );
      return;
    }
    try {
      //  FIXED: Compute groupPath before saving
      final groupPath = await _buildGroupPath(parentFolder.trim());

      final data = {
        'name': name.trim(),
        'parentFolder': parentFolder.trim(),
        'groupPath': groupPath, //  ADDED THIS
        'address': address.trim(),
        'city': city.trim(),
        'pin': pin.trim(),
        'state': state.trim(),
        'billFormat': int.tryParse(billFormat.trim()) ?? 1,
        'panItNo': panItNo.trim(),
        'salesTaxNo': salesTaxNo.trim(),
        'bankAcNo': bankAcNo.trim(),
        'openingBalance': double.tryParse(openingBalance.trim()) ?? 0.0,
        'msme': msme.trim(),
        'contact': contact.trim(),
        'email': email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (isEdit && selectedLedgerId != null) {
        final previousData = _loadedLedgerData ?? <String, dynamic>{};
        final changedField = _changedLedgerField(previousData, data);
        await _accountCollection('ledgers').doc(selectedLedgerId).update(data);
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.updated,
          title: 'Ledger updated',
          body: '${data['name']} was updated successfully.',
          source: 'Ledger Management',
          payload: {
            'module': 'ledger',
            'entityType': 'Ledger',
            'entityName': data['name']?.toString(),
            'identifier': data['name']?.toString(),
            'partyName': data['name']?.toString(),
            'entityId': selectedLedgerId,
            'changedField': changedField.key,
            'newValue': changedField.value,
          },
        );}
        CustomSnackBar.show(
          context,
          message: 'Ledger Updated Suceessfully',
          type: SnackBarType.warning,
        );
      } else {
        final docRef = await _accountCollection('ledgers').add(data);
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.created,
          title: 'Ledger created',
          body: '${data['name']} was created successfully.',
          source: 'Ledger Management',
          payload: {
            'module': 'ledger',
            'entityType': 'Ledger',
            'entityName': data['name']?.toString(),
            'identifier': data['name']?.toString(),
            'partyName': data['name']?.toString(),
            'entityId': docRef.id,
            'primaryDetail': data['parentFolder']?.toString() ?? '',
            'secondaryDetail': data['contact']?.toString() ?? '',
          },
        );}
        CustomSnackBar.show(
          context,
          message: 'Ledger added successfully',
          type: SnackBarType.success,
        );
      }
      setState(() {
        rightPaneMode = RightPaneMode.empty;
        selectedLedgerId = null;
        _loadedLedgerData = null;
      });
    } catch (e) {
      CustomSnackBar.show(
        context,
        message: 'Error saving ledger!',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _deleteLedger(String ledgerId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Ledger'),
        content: const Text('Are you sure you want to delete this ledger?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _accountCollection('ledgers').doc(ledgerId).delete();
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.deleted,
          title: 'Ledger deleted',
          body: 'A ledger was deleted successfully.',
          source: 'Ledger Management',
          payload: {
            'module': 'ledger',
            'entityType': 'Ledger',
            'entityName': ledgerId,
            'identifier': ledgerId,
            'partyName': ledgerId,
          },
        );}
        setState(() {
          rightPaneMode = RightPaneMode.empty;
          selectedLedgerId = null;
        });
        CustomSnackBar.show(
          context,
          message: 'Ledger deleted successfully',
          type: SnackBarType.error,
        );
      } catch (e) {
        CustomSnackBar.show(
          context,
          message: 'Error deleting ledger : $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Iconsax.folder_open, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('Select a ledger to view details',
              style: TextStyle(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }
}
