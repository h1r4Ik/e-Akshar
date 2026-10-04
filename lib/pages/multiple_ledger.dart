import 'package:e_akshar/pages/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class MultipleLedgerScreen extends StatefulWidget {
  final String? initialLedgerId;
  const MultipleLedgerScreen({super.key, this.initialLedgerId});

  @override
  State<MultipleLedgerScreen> createState() => _MultipleLedgerScreenState();
}

enum RightPaneMode {
  empty,
  details,
  add,
  edit,
}

class _MultipleLedgerScreenState extends State<MultipleLedgerScreen> {
  String? selectedLedgerId;
  String? selectedGroupName;
  RightPaneMode rightPaneMode = RightPaneMode.empty;
  TextEditingController groupSearchController = TextEditingController();
  TextEditingController ledgerSearchController = TextEditingController();
  String groupSearchQuery = '';
  String ledgerSearchQuery = '';
  VoidCallback? _mobileRebuildCallback;
  bool _ledgerDataLoaded = false;
  Map<String, dynamic>? _loadedLedgerData;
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
  final TextEditingController panItController = TextEditingController();
  final TextEditingController salesTaxController = TextEditingController();
  final TextEditingController bankAcController = TextEditingController();
  final TextEditingController msmeController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  bool _showLedgerSearch = false;
  bool _showGroupSearch = false;
  late FocusNode _groupSearchFocusNode;
  late FocusNode _ledgerSearchFocusNode;

  final TextEditingController openingBalanceController =
      TextEditingController();
  String? selectedParentFolder;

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
  void initState() {
    super.initState();
    if (widget.initialLedgerId != null && widget.initialLedgerId!.isNotEmpty) {
      selectedLedgerId = widget.initialLedgerId;
      rightPaneMode = RightPaneMode.details;
    }
    _groupSearchFocusNode = FocusNode();
    _ledgerSearchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    groupSearchController.dispose();
    ledgerSearchController.dispose();
    _groupSearchFocusNode.dispose();
    _ledgerSearchFocusNode.dispose();
    nameController.dispose();
    addressController.dispose();
    cityController.dispose();
    stateController.dispose();
    billFormatController.dispose();
    pinController.dispose();

    panItController.dispose();
    salesTaxController.dispose();
    bankAcController.dispose();
    msmeController.dispose();
    contactController.dispose();
    emailController.dispose();
    openingBalanceController.dispose();
    _mobileRebuildCallback = null;
    super.dispose();
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    // Notify mobile page to rebuild when parent state changes
    _mobileRebuildCallback?.call();
  }

  void _clearForm({bool preserveParent = false}) {
    nameController.clear();
    addressController.clear();
    cityController.clear();
    stateController.clear();
    billFormatController.clear();
    pinController.clear();
    panItController.clear();
    salesTaxController.clear();
    bankAcController.clear();
    openingBalanceController.clear();
    msmeController.clear();
    contactController.clear();
    emailController.clear();
    if (!preserveParent) selectedParentFolder = null;
    _ledgerDataLoaded = false;
  }

  Future<void> _loadLedgerForEdit() async {
    if (selectedLedgerId == null) return;
    final doc = await _accountCollection('ledgers')
        .doc(selectedLedgerId)
        .get();
    if (!doc.exists) return;
    final data = doc.data()!;
    _loadedLedgerData = Map<String, dynamic>.from(data);
    nameController.text = data['name'] ?? '';
    addressController.text = data['address'] ?? '';
    cityController.text = data['city'] ?? '';
    stateController.text = data['state'] ?? '';
    billFormatController.text = data['billFormat']?.toString() ?? '1';
    pinController.text = data['pin'] ?? '';
    panItController.text = data['panItNo'] ?? '';
    salesTaxController.text = data['salesTaxNo'] ?? '';
    bankAcController.text = data['bankAcNo'] ?? '';
    openingBalanceController.text = data['openingBalance']?.toString() ?? '';
    msmeController.text = data['msme'] ?? '';
    contactController.text = data['contact'] ?? '';
    emailController.text = data['email'] ?? '';
    selectedParentFolder = data['parentFolder'];
    setState(() {});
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
      const MapEntry('salesTaxNo', 'GSTN'),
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
    final bool isMobile = MediaQuery.of(context).size.width <= 800;

    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        return Container(
          color: Theme.of(context).scaffoldBackgroundColor,
            padding: isMobile
              ? const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
              : const EdgeInsets.all(40),
          child: _buildLedgerForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedLedgerId == null) return _emptyState();
        if (!_ledgerDataLoaded) {
          _loadLedgerForEdit();
          _ledgerDataLoaded = true;
        }
        return Container(
                    color: Theme.of(context).scaffoldBackgroundColor,

            padding: isMobile
              ? const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 30),
          child: _buildLedgerForm(isEdit: true),
        );
      case RightPaneMode.details:
        if (selectedLedgerId == null) return _emptyState();
        return StreamBuilder<DocumentSnapshot>(
          stream: _accountCollection('ledgers')
              .doc(selectedLedgerId)
              .snapshots(),
          builder: (context, snapshot) {
           
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _emptyState();
            }
            final ledger = snapshot.data!.data() as Map<String, dynamic>;
            final isMobileView = isMobile;
            return SingleChildScrollView(
              child: Container(
                          color: Theme.of(context).scaffoldBackgroundColor,

                padding: isMobileView
                    ? const EdgeInsets.only(
                        left: 20, right: 20, top: 25, bottom: 30)
                    : const EdgeInsets.all(40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                      Text('Ledger Details',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color )),
                    ]),
                    const SizedBox(height: 20),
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
                    _buildDetailRow('GSTN.', ledger['salesTaxNo'] ?? ''),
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
              color: const Color.fromARGB(255, 180, 180, 180), width: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text('$label:',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerForm({required bool isEdit}) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isEdit ? 'Edit Ledger' : 'Add New Ledger',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: _accountCollection('groups')
                .where('category', isEqualTo: 'multiple')
                .snapshots(),
            builder: (context, snapshot) {
              final groups = snapshot.data?.docs ?? [];
              // Remove duplicates using Set
              final uniqueGroupNames =
                  {...groups.map((doc) => doc['name'] as String)}.toList();
              final groupNames = [''] + uniqueGroupNames;

              // Ensure initialValue exists in the list, otherwise default to ''
              final initialVal = (selectedParentFolder != null &&
                      groupNames.contains(selectedParentFolder))
                  ? selectedParentFolder
                  : '';

              return DropdownButtonFormField<String>(
                initialValue: initialVal,
                decoration: const InputDecoration(
                  labelText: 'Parent Folder (optional)',
                  border: OutlineInputBorder(),
                ),
                items: groupNames.map((parent) {
                  return DropdownMenuItem<String>(
                    value: parent,
                    child: Text(parent.isEmpty ? 'None (Root Level)' : parent,                                      style: TextStyle(fontSize: 16,color: Theme.of(context).textTheme.bodySmall?.color),
),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedParentFolder =
                        (value != null && value.isNotEmpty) ? value : null;
                  });
                },
              );
            },
          ),
          const SizedBox(height: 15),
          TextField(
            controller: nameController,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

            decoration: const InputDecoration(
              labelText: 'Name*',
              border: OutlineInputBorder(),
            ),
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
            controller: stateController,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

            decoration: const InputDecoration(
              labelText: 'State',
              border: OutlineInputBorder(),
            ),
          ),
          if (selectedParentFolder == 'Sundry Creditors')
            const SizedBox(height: 15),
          if (selectedParentFolder == 'Sundry Creditors')
            TextField(
              controller: billFormatController,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

              decoration: const InputDecoration(
                labelText: 'Format (For Sundry Creditors Only)',
                border: OutlineInputBorder(),
              ),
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
            controller: panItController,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

            decoration: const InputDecoration(
              labelText: 'PAN/IT No.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: salesTaxController,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

            decoration: const InputDecoration(
              labelText: ' GSTN.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: bankAcController,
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
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
  }

  Widget _emptyState() {
    return Container(
  color: Theme.of(context).scaffoldBackgroundColor,

      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Iconsax.folder_open, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Select a ledger to view details',
                style: TextStyle(color: Colors.grey, fontSize: 16)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 800;
    bool isEdit = rightPaneMode == RightPaneMode.edit;
    bool isAdd = rightPaneMode == RightPaneMode.add;

    return Stack(
      children: [
        Scaffold(
          body: Row(
            children: [
              // LEFT PANE: Groups List
              Expanded(
                flex: 2,
                child: Container(decoration: BoxDecoration(
                           color: Theme.of(context).scaffoldBackgroundColor,
border: isMobile?  Border():Border(
                      right: BorderSide(
                        color: Theme.of(context).dividerColor.withAlpha(100),
                        width: 2,
                      ),
                    ),),
                  child: Column(
                    children: [
                      // Ledger Header
                      Container(
                        margin: MediaQuery.of(context).size.width < 800
                            ? const EdgeInsets.only(top: 30)
                            : const EdgeInsets.all(0),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                           color: Theme.of(context).appBarTheme.backgroundColor,

                          border: Border(
                              bottom:
                                  BorderSide(color: Colors.grey, width: 0.5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Placeholder for back button on mobile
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
                               const SizedBox(width: 10),
                              _showGroupSearch?
                              Expanded(
                                child: TextField(
                                  controller: groupSearchController,
                                  focusNode: _groupSearchFocusNode,
                                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface,fontSize: 17),
                                  decoration: InputDecoration(
                                    hintText: 'Search groups',
                                    border: InputBorder.none,
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      groupSearchQuery = value.toLowerCase();
                                    });
                                  },
                                ),
                              ):
                              
                            Text('Multiple Ledgers',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: _showGroupSearch ? const Icon(Icons.close) : const Icon(Icons.search),
                                  onPressed: () {
                                    final willShow = !_showGroupSearch;
                                    setState(() {
                                      _showGroupSearch = willShow;
                                      if (!willShow) {
                                        groupSearchController.clear();
                                        groupSearchQuery = '';
                                      }
                                    });
                                    if (willShow) {
                                      WidgetsBinding.instance.addPostFrameCallback((_) {
                                        _groupSearchFocusNode.requestFocus();
                                      });
                                    } else {
                                      _groupSearchFocusNode.unfocus();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Search Groups
                      // Add state variable:

// Then in the header:

// And show TextField only if _showGroupSearch is true
                      const SizedBox(height: 20),

                       Container(
                    margin: const EdgeInsets.only(left: 16, right: 16),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor.withAlpha(150),
                                borderRadius: BorderRadius.circular(25),),
                                child:
                            
                      SingleChildScrollView(

                        child:
                    StreamBuilder<QuerySnapshot>(
                          stream: _accountCollection('groups')
                              .where('category', isEqualTo: 'multiple')
                              .orderBy('name', descending: false)
                              .snapshots(),
                          builder: (context, snapshot) {
                           

                            if (!snapshot.hasData ||
                                snapshot.data!.docs.isEmpty) {
                              return const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Iconsax.folder_2,
                                        size: 48, color: Colors.grey),
                                    SizedBox(height: 16),
                                    Text('No groups found',
                                        style: TextStyle(color: Colors.grey)),
                                  ],
                                ),
                              );
                            }

                            final filteredDocs =
                                snapshot.data!.docs.where((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final name =  
                                  data['name']?.toString().toLowerCase() ?? '';
                              return name.contains(groupSearchQuery);
                            }).toList();

                            return  ListView.builder(
                              padding: EdgeInsets.zero,

                               shrinkWrap: true,
                              itemCount: filteredDocs.length,
                              itemBuilder: (context, index) {
                                final doc = filteredDocs[index];
                                bool isLastItem = index == filteredDocs.length - 1;
                                bool isFirstItem = index == 0;
                                final data = doc.data() as Map<String, dynamic>;
                                final isSelected = selectedGroupName == doc.id;
                                final hasParent = data['parentGroup'] != null &&
                                  data['parentGroup'].isNotEmpty;
                                final subGroupsCount =
                                    data['subGroups']?.length ?? 0;
                                    final name = data['name'] ?? 'Unnamed Group';

                                return Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10,horizontal: 10),

                             
                                  decoration: BoxDecoration(
                                    color: isSelected? Theme.of(context).secondaryHeaderColor.withAlpha(30):null,
                                    borderRadius:isLastItem ? BorderRadius.only(bottomLeft: Radius.circular(25), bottomRight: Radius.circular(25)): isFirstItem? BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)): null,
                                  border:isLastItem ? null : Border(bottom: BorderSide(
                                                                          color:Theme.of(context).secondaryHeaderColor.withAlpha(150),

   width: isSelected ? 1 : 1,
                                    ))
                                  ),
                                  child: ListTile(
                                          title: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  data['name'] ??
                                                      'Unnamed Group',
                                                  style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.normal,
                                                        fontSize: 17,
                                                    color: Theme.of(context).textTheme.bodySmall?.color
                                                  ),
                                                ),
                                              ),
                                              if (subGroupsCount > 0)
                                                Material(
                                                  elevation: 2,
                                                  color: Colors.black,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  shadowColor: Colors.black,
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 5,
                                                        vertical: 5),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Theme.of(context).scaffoldBackgroundColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                    child: Text(
                                                      '+$subGroupsCount',
                                                      style:  TextStyle(
                                                        fontSize: 12,
                                                        color:Theme.of(context).textTheme.bodySmall?.color,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          
                                          subtitle: Row(
                                            
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                data['type'] ?? 'No',
                                                style: TextStyle(
                                                  color:Theme.of(context).textTheme.bodyLarge?.color,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              if (hasParent)
                                                const SizedBox(width: 10),
                                              if (hasParent)
                                                Text('|',
                                                    style: TextStyle(
                                                      color: Theme.of(context).textTheme.bodySmall?.color,
                                                      fontSize: 13,
                                                    )),
                                              if (hasParent)
                                                const SizedBox(width: 10),
                                              if (hasParent)
                                                Text(
                                                  'Parent: ${data['parentGroup']}',
                                                  style: TextStyle(
                                                    color: Colors.orange,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          onTap: () {
                                            setState(() {
                                              selectedGroupName = name;
                                              selectedLedgerId = null;
                                              rightPaneMode =
                                                  RightPaneMode.empty;
                                              isMobile?Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                      builder: (context) =>
                                                          _RightPaneScreen(
                                                            selectedGroupName: name,
                                                            parentState: this,
                                                          ))):null;
                                            });
                                          },
                                        ),
                                    
                                  
                                );
                              },
                            );
                          },
                        ),
                   ), ),  
                ],
                  ),
                ),
              ),

              if (MediaQuery.of(context).size.width > 800)
                // RIGHT PANE: Ledgers + CRUD
                Expanded(
                    flex: 3,
                    child: _RightPaneScreen(
                      selectedGroupName: selectedGroupName ?? '',
                      parentState: this,
                    )),

              
            ],
          ),
        ),
        if (!isMobile &&
            (selectedLedgerId != null ||
                !isMobile && rightPaneMode == RightPaneMode.add))
          Positioned(
            top: 70,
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
                                        color: const Color.fromARGB(
                                            255, 152, 152, 152),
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
                                onTap: () => _saveLedger(isEdit: isEdit),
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
                                                     color: Theme.of(context).textTheme.bodySmall?.color,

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

  Future<void> _saveLedger({required bool isEdit}) async {
    if (nameController.text.trim().isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'Ledger name is required',
        type: SnackBarType.warning,
      );
      return;
    }

    try {
      // Build group path
      final groupPath = await _buildGroupPath(selectedParentFolder ?? '');

      final ledgerData = {
        'name': nameController.text.trim(),
        'parentFolder': selectedParentFolder ?? '',
        'groupPath': groupPath,
        'address': addressController.text.trim(),
        'state': stateController.text.trim(),
        'billFormat': int.tryParse(billFormatController.text.trim()) ?? 1,
        'pin': pinController.text.trim(),
        'panItNo': panItController.text.trim(),
        'salesTaxNo': salesTaxController.text.trim(),
        'bankAcNo': bankAcController.text.trim(),
        'openingBalance':
            double.tryParse(openingBalanceController.text.trim()) ?? 0.0,
        'msme': msmeController.text.trim(),
        'contact': contactController.text.trim(),
        'email': emailController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isEdit && selectedLedgerId != null) {
          final previousData = _loadedLedgerData ?? <String, dynamic>{};
          final changedField = _changedLedgerField(previousData, ledgerData);
            await _accountCollection('ledgers')
            .doc(selectedLedgerId)
            .update(ledgerData);
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.updated,
          title: 'Ledger updated',
          body: '${ledgerData['name']} was updated successfully.',
          source: 'Ledger Management',
          payload: {
            'module': 'ledger',
            'entityType': 'Ledger',
            'entityName': ledgerData['name']?.toString(),
            'identifier': ledgerData['name']?.toString(),
            'partyName': ledgerData['name']?.toString(),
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
        return;
      } else {
        final docRef = await _accountCollection('ledgers').add(ledgerData);
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.created,
          title: 'Ledger created',
          body: '${ledgerData['name']} was created successfully.',
          source: 'Ledger Management',
          payload: {
            'module': 'ledger',
            'entityType': 'Ledger',
            'entityName': ledgerData['name']?.toString(),
            'identifier': ledgerData['name']?.toString(),
            'partyName': ledgerData['name']?.toString(),
            'entityId': docRef.id,
            'primaryDetail': ledgerData['parentFolder']?.toString() ?? '',
            'secondaryDetail': ledgerData['contact']?.toString() ?? '',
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
        _ledgerDataLoaded = false;
      });
    } catch (e) {
      CustomSnackBar.show(
        context,
        message: 'Error saving ledger!',
        type: SnackBarType.error,
      );
    }
  }

  Widget _RightpaneContent() {
    final isMobile = MediaQuery.of(context).size.width <= 800;

    return Container(
               color: Theme.of(context).scaffoldBackgroundColor,

      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(0),
            decoration: const BoxDecoration(
              border:
                  Border(bottom: BorderSide(color: Colors.grey, width: 0.5)),
            ),
          ),
         const SizedBox(height: 20),
          Expanded(
            child: Builder(
              builder: (context) {
                if (rightPaneMode != RightPaneMode.empty) {
                  return _buildRightPaneContent();
                }
                if (selectedGroupName == null) {
                  return const Center(
                    child: Text(
                      'Select a group from left to view ledgers',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return StreamBuilder<QuerySnapshot>(
                  stream: _accountCollection('ledgers')
                      .where('groupPath', arrayContains: selectedGroupName)
                      .snapshots(),
                  builder: (context, snapshot) {
                         

                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Iconsax.profile_2user,
                                      size: 48, color: Colors.grey),
                                  SizedBox(height: 16),
                                  Text('No ledgers found',
                                      style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                            );
                          }

                          final filteredDocs = snapshot.data!.docs.where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final name =
                                data['name']?.toString().toLowerCase() ?? '';
                            return name.contains(ledgerSearchQuery);
                          }).toList();

                          if (filteredDocs.isEmpty) {
                            return const Center(
                              child: Text('No matching ledgers',
                                  style: TextStyle(color: Colors.grey)),
                            );
                          }
                          final isDesktop = !isMobile;
                          if (isDesktop && selectedLedgerId != null && selectedLedgerId!.isNotEmpty) {
                            final selectedIndex = filteredDocs.indexWhere((doc) => doc.id == selectedLedgerId);
                            if (selectedIndex != -1) {
                              final selectedDoc = filteredDocs[selectedIndex];
                              final otherDocs = List<QueryDocumentSnapshot>.from(filteredDocs)..removeAt(selectedIndex);

                              Widget buildMultipleLedgerTile(QueryDocumentSnapshot doc, {required bool isSelected, bool isSticky = false}) {
                                final data = doc.data() as Map<String, dynamic>;
                                final String ledgerName = data['name'] ?? 'Unnamed Ledger';
                                final String parentFolder = data['parentFolder'] ?? '';
                                final String contact = data['contact'] ?? '';
                                final String openingBalance = (data['openingBalance'] ?? 0).toString();

                                return Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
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
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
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
                                        buildMultipleLedgerTile(selectedDoc, isSelected: true, isSticky: true),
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
                                          return buildMultipleLedgerTile(doc, isSelected: false);
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }
                          }

                          return Container(
                            margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).cardColor.withAlpha(150),
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: ListView.builder(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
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
                                final String openingBalance =
                                    (data['openingBalance'] ?? 0).toString();

                                return Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Theme.of(context).secondaryHeaderColor.withAlpha(30)
                                        : null,
                                    borderRadius: isLastItem
                                        ? const BorderRadius.only(
                                            bottomLeft: Radius.circular(25),
                                            bottomRight: Radius.circular(25),
                                          )
                                        : isFirstItem
                                            ? const BorderRadius.only(
                                                topLeft: Radius.circular(25),
                                                topRight: Radius.circular(25),
                                              )
                                            : null,
                                    border: isLastItem
                                        ? null
                                        : Border(
                                            bottom: BorderSide(
                                              color: Theme.of(context)
                                                  .secondaryHeaderColor
                                                  .withAlpha(150),
                                              width: 1,
                                            ),
                                          ),
                                  ),
                                  child: ListTile(
                                    contentPadding:
                                        const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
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
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Theme.of(context).scaffoldBackgroundColor,
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                openingBalance,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      Theme.of(context).textTheme.bodySmall?.color,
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
                                              child: GestureDetector(
                                                onLongPress: () {
                                                  Clipboard.setData(
                                                      ClipboardData(text: contact));
                                                  CustomSnackBar.show(
                                                    context,
                                                    message: 'Contact Copied to Clipboard',
                                                    type: SnackBarType.success,
                                                  );
                                                },
                                                onSecondaryTap: () {
                                                  Clipboard.setData(
                                                      ClipboardData(text: contact));
                                                  CustomSnackBar.show(
                                                    context,
                                                    message: 'Contact Copied to Clipboard',
                                                    type: SnackBarType.success,
                                                  );
                                                },
                                                child: Text(
                                                  contact,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: Theme.of(context).textTheme.bodyLarge?.color,
                                                    fontSize: 14,
                                                  ),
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
                          );
                        },
                      );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteLedger(String ledgerId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Ledger'),
        content: const Text(
            'Are you sure you want to delete this ledger? This will also remove it from parent groups.'),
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
        await _accountCollection('ledgers')
            .doc(ledgerId)
            .delete();
        if(!kDebugMode){ await AppNotificationService.instance.record(
          kind: AppNotificationKind.deleted,
          title: 'Ledger deleted',
          body: 'A ledger was deleted successfully.',
          source: 'Ledger Management',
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
}

// Add this new page class at the end of the file, before the closing brace

class _RightPaneScreen extends StatefulWidget {
  final String selectedGroupName;
  final _MultipleLedgerScreenState parentState;

  const _RightPaneScreen({
    required this.selectedGroupName,
    required this.parentState,
  });

  @override
  State<_RightPaneScreen> createState() => _RightPaneScreenState();
}

class _RightPaneScreenState extends State<_RightPaneScreen> {
  late VoidCallback _rebuildCallback;

  final TextEditingController ledgerSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Register callback to rebuild this widget when parent state changes
    _rebuildCallback = () {
      if (mounted) setState(() {});
    };
    widget.parentState._mobileRebuildCallback = _rebuildCallback;
  }

  @override
  void dispose() {
    widget.parentState._mobileRebuildCallback = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width <= 800;
    bool isEdit = widget.parentState.rightPaneMode == RightPaneMode.edit;
    bool isAdd = widget.parentState.rightPaneMode == RightPaneMode.add;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            leading: isMobile
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),color: Theme.of(context).iconTheme.color,
                    onPressed: () => Navigator.pop(context),
                  )
                : null,
            title: widget.parentState._showLedgerSearch
                ? TextField(
                    controller: widget.parentState.ledgerSearchController,
                    focusNode: widget.parentState._ledgerSearchFocusNode,
                    autofocus: true,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Search ledger...',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    onChanged: (value) {
                      widget.parentState.setState(() {
                        widget.parentState.ledgerSearchQuery = value.toLowerCase();
                      });
                    },
                  )
                : Text(
                  (RightPaneMode.details == widget.parentState.rightPaneMode ||
                      RightPaneMode.edit == widget.parentState.rightPaneMode)
                    ? (widget.parentState._loadedLedgerData?['name']?.toString() ??
                      (widget.parentState.rightPaneMode == RightPaneMode.edit
                        ? 'Edit Ledger'
                        : 'Ledger Details'))
                    : widget.selectedGroupName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            actions: [
                                if(widget.parentState.rightPaneMode != RightPaneMode.details && widget.parentState.rightPaneMode != RightPaneMode.edit)

              IconButton(
                icon: widget.parentState._showLedgerSearch ? const Icon(Icons.close) : const Icon(Icons.search),
                color: Theme.of(context).iconTheme.color,
                onPressed: () {
                  final willShow = !widget.parentState._showLedgerSearch;
                  setState(() {
                    widget.parentState._showLedgerSearch = willShow;
                    if (!willShow) {
                      widget.parentState.ledgerSearchController.clear();
                      widget.parentState.ledgerSearchQuery = '';
                    }
                  });
                  if (willShow) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      widget.parentState._ledgerSearchFocusNode.requestFocus();
                    });
                  } else {
                    widget.parentState._ledgerSearchFocusNode.unfocus();
                  }
                },
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    widget.parentState.rightPaneMode = RightPaneMode.add;
                    widget.parentState.selectedLedgerId = null;
                    // default parent folder to the group shown in this right pane
                    widget.parentState.selectedParentFolder =
                        widget.selectedGroupName;
                    widget.parentState._clearForm(preserveParent: true);
                  });
                },
                icon: const Icon(
                  Iconsax.add,
                  size: 28,
                ),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Theme.of(context).iconTheme.color
                ),
              ),
            ],
          ),
          body: widget.parentState._RightpaneContent(),
        ),
        // Mobile Positioned Widget
        if (isMobile &&
            (widget.parentState.selectedLedgerId != null ||
                widget.parentState.rightPaneMode == RightPaneMode.add))
          Positioned(
            top: 100,
            right: 10,
            child: SizedBox(
              height: 40,
              width: isEdit || isAdd ? 45 : 90,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color.fromARGB(255, 152, 152, 152),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                    child: Container(
                      decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,

                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isEdit || isAdd)
                            GestureDetector(
                              onTap: () => widget.parentState
                                  ._saveLedger(isEdit: isEdit),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Row(
                                  children: [
                                    Icon(Icons.save,
                                        size: 20,
                                        color: Theme.of(context).iconTheme.color,),
                                  ],
                                ),
                              ),
                            ),
                          if (!isEdit && !isAdd)
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  widget.parentState.rightPaneMode =
                                      RightPaneMode.edit;
                                });
                              },
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  border: Border(
                                    right: BorderSide(
                                      width: 1,
                                      color: const Color.fromARGB(
                                          255, 152, 152, 152),
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.edit,
                                        size: 20,
                                                                               color: Theme.of(context).iconTheme.color),
                                  ],
                                ),
                              ),
                            ),
                          if (!isEdit && !isAdd)
                            GestureDetector(
                              onTap: () => widget.parentState._deleteLedger(
                                  widget.parentState.selectedLedgerId!),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Row(
                                  children: [
                                    Icon(Icons.delete,
                                        size: 20,
                                        color: Theme.of(context).iconTheme.color),
                                  ],
                                ),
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
