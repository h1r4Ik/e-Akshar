import 'package:e_akshar/pages/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';

class MultipleLedgerScreen extends StatefulWidget {
  const MultipleLedgerScreen({super.key});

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

  final TextEditingController openingBalanceController =
      TextEditingController();
  String? selectedParentFolder;

  @override
  void dispose() {
    groupSearchController.dispose();
    ledgerSearchController.dispose();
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
    final doc = await FirebaseFirestore.instance
        .collection('ledgers')
        .doc(selectedLedgerId)
        .get();
    if (!doc.exists) return;
    final data = doc.data()!;
    nameController.text = data['name'] ?? '';
    addressController.text = data['address'] ?? '';
    cityController.text = data['city'] ?? '';
    stateController.text = data['state'] ?? '';
     billFormatController.text =  data['billFormat']?.toString() ?? '1';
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

  Widget _buildRightPaneContent() {
    isMobile() {
      return MediaQuery.of(context).size.width <= 800;
    }

    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: isMobile()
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
          color: const Color(0xFFF8FAFF),
          padding: isMobile()
              ? const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 30),
          child: _buildLedgerForm(isEdit: true),
        );
      case RightPaneMode.details:
        if (selectedLedgerId == null) return _emptyState();
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('ledgers')
              .doc(selectedLedgerId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                  child: JumpingDots(
                color: Colors.grey,
                numberOfDots: 4,
                innerPadding: 4,
              ));
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _emptyState();
            }
            final ledger = snapshot.data!.data() as Map<String, dynamic>;
            final isMobileView = isMobile();
            return SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF8FAFF),
                padding: isMobileView
                    ? const EdgeInsets.only(left: 20,right: 20,top: 25,bottom: 30)
                    : const EdgeInsets.all(40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(mainAxisAlignment: MainAxisAlignment.start, children: [
                      Text('Ledger Details',
                          style: AppWidget.headerTextFieldStyle()),
                    ]),
                    const SizedBox(height: 20),
                      _buildDetailRow('Name', ledger['name'] ?? 'N/A'),
                    _buildDetailRow(
                        'Parent Folder', ledger['parentFolder'] ?? 'None'),
                    _buildDetailRow('Address', ledger['address'] ?? ''),
                    _buildDetailRow('City', ledger['city'] ?? ''),
                    _buildDetailRow('PIN', ledger['pin'] ?? ''),
                    _buildDetailRow('State', ledger['state'] ?? ''),
                     if(ledger['parentFolder'] == 'Sundry Creditors')_buildDetailRow('Format',  (ledger['billFormat']?.toString()?? '1')),
                    _buildDetailRow('PAN / IT No.', ledger['panItNo'] ?? ''),
                    _buildDetailRow(
                        'GSTN.', ledger['salesTaxNo'] ?? ''),
                    _buildDetailRow('Bank A/c No.', ledger['bankAcNo'] ?? ''),
                    _buildDetailRow('Opening Balance',
                        (ledger['openingBalance']?.toString() ?? '0')),
                    _buildDetailRow('Contact', ledger['contact'] ?? ''),
                    _buildDetailRow('Email', ledger['email'] ?? ''),
                    _buildDetailRow(
                        'Created',
                        ledger['createdAt'] != null
                            ? ledger['createdAt'].toDate().toString()
                            : 'N/A'),],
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
                style: AppWidget.settingTextFieldStyle()
                    .copyWith(color: Colors.black)),
          ),
          Expanded(
            child: Text(value, style: AppWidget.lightTextFieldStyle()),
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
              style: AppWidget.headerTextFieldStyle()),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('groups')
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
                    child: Text(parent.isEmpty ? 'None (Root Level)' : parent),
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
            decoration: const InputDecoration(
              labelText: 'Name*',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: addressController,
            decoration: const InputDecoration(
              labelText: 'Address',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 15),
          TextField(
            controller: stateController,
            decoration: const InputDecoration(
              labelText: 'State',
              border: OutlineInputBorder(),
            ),
          ),
         
               if(selectedParentFolder== 'Sundry Creditors')
              const SizedBox(height: 15),
            if(selectedParentFolder == 'Sundry Creditors')
            TextField(
              controller: billFormatController,
              decoration: const InputDecoration(
                labelText: 'Format (For Sundry Creditors Only)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
          TextField(
            controller: pinController,
            decoration: const InputDecoration(
              labelText: 'PIN',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 15),
          TextField(
            controller: panItController,
            decoration: const InputDecoration(
              labelText: 'PAN/IT No.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: salesTaxController,
            decoration: const InputDecoration(
              labelText: ' GSTN.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: bankAcController,
            decoration: const InputDecoration(
              labelText: 'Bank A/c No.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: openingBalanceController,
            decoration: const InputDecoration(
              labelText: 'Opening Balance',
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: msmeController,
            decoration: const InputDecoration(
              labelText: 'MSME Reg. No.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: contactController,
            decoration: const InputDecoration(
              labelText: 'Contact',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 15),
          TextField(
            controller: emailController,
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
      color: const Color(0xFFF8FAFF),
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
                child: Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      // Ledger Header
                      Container(
                        margin: MediaQuery.of(context).size.width < 800
                            ? const EdgeInsets.only(top: 30)
                            : const EdgeInsets.all(0),
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          border: Border(
                              bottom:
                                  BorderSide(color: Colors.grey, width: 0.5)),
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
                            Text('Multiple Ledgers',
                                style: AppWidget.boldTextFieldStyle()),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.search),
                                  onPressed: () {
                                    setState(() =>
                                        _showGroupSearch = !_showGroupSearch);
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
                      if (_showGroupSearch)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextField(
                            controller: groupSearchController,
                            onChanged: (value) {
                              setState(() {
                                groupSearchQuery = value.toLowerCase();
                              });
                            },
                            decoration: InputDecoration(
                              hintText: 'Search groups',
                              border: OutlineInputBorder(
                                borderRadius: isMobile
                                    ? BorderRadius.circular(25)
                                    : BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      if (!_showGroupSearch) SizedBox(height: 20),

                      // Groups List
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('groups')
                              .where('category', isEqualTo: 'multiple')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return Center(
                                  child: JumpingDots(
                                color: Colors.grey,
                                numberOfDots: 4,
                                innerPadding: 4,
                              ));
                            }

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

                            return ListView.builder(
                              padding: EdgeInsets.only(top: 0, bottom: 20),
                              itemCount: filteredDocs.length,
                              itemBuilder: (context, index) {
                                final doc = filteredDocs[index];
                                final data = doc.data() as Map<String, dynamic>;
                                final name = data['name'] ?? 'Unnamed Group';
                                final isSelected = selectedGroupName == name;
                                final hasParent = data['parentGroup'] != null &&
                                    data['parentGroup'].toString().isNotEmpty;
                                final subGroupsCount =
                                    data['subGroups']?.length ?? 0;

                                return Container(
                                  margin: isMobile
                                  ? const EdgeInsets.only(bottom: 10,left: 16,right: 16)
                                  :const EdgeInsets.symmetric( horizontal: 16, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color.fromARGB(
                                            130, 227, 242, 253)
                                        : Colors.white,
                                    borderRadius: isMobile
                                        ? BorderRadius.circular(25)
                                        : BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                      width: isSelected ? 1 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 1,
                                        child: Material(
                                          elevation: 2,
                                          color: Colors.black,
                                          borderRadius: isMobile
                                              ? BorderRadius.circular(25)
                                              : BorderRadius.only(
                                                  topRight: Radius.circular(20),
                                                  bottomRight:
                                                      Radius.circular(20),
                                                  topLeft: Radius.circular(8),
                                                  bottomLeft:
                                                      Radius.circular(8)),
                                          shadowColor: Colors.black,
                                          child: Container(
                                            margin: EdgeInsets.all(0),
                                            padding: EdgeInsets.symmetric(
                                                vertical: 25, horizontal: 0),
                                            decoration: BoxDecoration(
                                                color: const Color.fromARGB(
                                                    255, 216, 216, 216),
                                                borderRadius: isMobile
                                                    ? BorderRadius.circular(25)
                                                    : BorderRadius.only(
                                                        topRight:
                                                            Radius.circular(20),
                                                        bottomRight:
                                                            Radius.circular(20),
                                                        topLeft:
                                                            Radius.circular(8),
                                                        bottomLeft:
                                                            Radius.circular(
                                                                8))),
                                            child: Icon(
                                              isSelected
                                                  ? Iconsax.verify
                                                  : Iconsax.folder_2,
                                              color: isSelected
                                                  ? const Color.fromARGB(
                                                      255, 3, 10, 42)
                                                  : Colors.grey,
                                              size: 25,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 5,
                                        child: ListTile(
                                          title: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  name,
                                                  style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.normal,
                                                    color: Colors.black,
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
                                                          const Color.fromARGB(
                                                              255,
                                                              216,
                                                              216,
                                                              216),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                    child: Text(
                                                      '+$subGroupsCount',
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        color: Color.fromARGB(
                                                            255, 39, 39, 39),
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          subtitle: Text(
                                            data['type'] ?? 'No type',
                                            style: TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                          onTap: () {
                                            setState(() {
                                              selectedGroupName = name;
                                              selectedLedgerId = null;
                                              rightPaneMode =
                                                  RightPaneMode.empty;
                                            });

                                            // Navigate to right pane on mobile
                                            if (isMobile) {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      _RightPaneScreen(
                                                    selectedGroupName: name,
                                                    parentState: this,
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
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
                          color: Colors.white.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: Colors.white.withOpacity(0.2)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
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
                                            color: const Color.fromARGB(
                                                255, 39, 39, 39),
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
                                            color: const Color.fromARGB(
                                                255, 39, 39, 39),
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
                                            color: const Color.fromARGB(
                                                255, 39, 39, 39),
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
        'billFormat':  int.tryParse(billFormatController.text.trim()) ?? 1,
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
        await FirebaseFirestore.instance
            .collection('ledgers')
            .doc(selectedLedgerId)
            .update(ledgerData);
        CustomSnackBar.show(
          context,
          message: 'Ledger Updated Suceessfully',
          type: SnackBarType.warning,
        );
        return;
      } else {
        await FirebaseFirestore.instance.collection('ledgers').add(ledgerData);
        CustomSnackBar.show(
          context,
          message: 'Ledger added successfully',
          type: SnackBarType.success,
        );
      }

      setState(() {
        rightPaneMode = RightPaneMode.empty;
        selectedLedgerId = null;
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
    isMobile() {
      return MediaQuery.of(context).size.width <= 800;
    }

    return Container(
      color: const Color(0xFFF8FAFF),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(0),
            decoration: const BoxDecoration(
              border:
                  Border(bottom: BorderSide(color: Colors.grey, width: 0.5)),
            ),
          ),
          if (_showLedgerSearch)
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: ledgerSearchController,
                onChanged: (value) =>
                    setState(() => ledgerSearchQuery = value.toLowerCase()),
                decoration: InputDecoration(  
                  hintText: 'Search ledgers',
                  border: OutlineInputBorder(
                      borderRadius: isMobile()? BorderRadius.circular(25):  BorderRadius.circular(8),),
                              
                ),
              ),
            ),
          // Ledger List or Details/Form
         
          if (!_showLedgerSearch) SizedBox(height: 20),
          Expanded(
            child: rightPaneMode != RightPaneMode.empty
                ? _buildRightPaneContent()
                : (selectedGroupName == null
                    ? const Center(
                        child: Text(
                          'Select a group from left to view ledgers',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('ledgers')
                            .where('groupPath',
                                arrayContains: selectedGroupName)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Center(
                                child: JumpingDots(
                              color: Colors.grey,
                              numberOfDots: 4,
                              innerPadding: 4,
                            ));
                          }

                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Iconsax.folder_2,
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

                          return ListView.builder(
                            padding: EdgeInsets.only(top: 0, bottom: 20),
                            itemCount: filteredDocs.length,
                            itemBuilder: (context, index) {
                              final doc = filteredDocs[index];
                              final data = doc.data() as Map<String, dynamic>;
                              final isSelected = selectedLedgerId == doc.id;

                              isMobile() {
                                return MediaQuery.of(context).size.width <= 800;
                              }

                              return Container(
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                                    
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color.fromARGB(130, 227, 242, 253)
                                      : Colors.white,
                                  borderRadius: isMobile()
                                      ? BorderRadius.circular(25)
                                      : BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                    width: isSelected ? 1 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 1,
                                      child: Material(
                                        elevation: 2,
                                        color: Colors.black,
                                        borderRadius: isMobile()
                                            ? BorderRadius.circular(25)
                                            : BorderRadius.only(
                                                topRight: Radius.circular(20),
                                                bottomRight:
                                                    Radius.circular(20),
                                                topLeft: Radius.circular(8),
                                                bottomLeft: Radius.circular(8)),
                                        shadowColor: Colors.black,
                                        child: Container(
                                          margin: EdgeInsets.all(0),
                                          padding: EdgeInsets.symmetric(
                                              vertical: 25, horizontal: 0),
                                          decoration: BoxDecoration(
                                              color: const Color.fromARGB(
                                                  255, 216, 216, 216),
                                              borderRadius: isMobile()
                                                  ? BorderRadius.circular(25)
                                                  : BorderRadius.only(
                                                      topRight:
                                                          Radius.circular(20),
                                                      bottomRight:
                                                          Radius.circular(20),
                                                      topLeft:
                                                          Radius.circular(8),
                                                      bottomLeft:
                                                          Radius.circular(8))),
                                          child: Icon(
                                            Iconsax.profile_2user,
                                            color: isSelected
                                                ? const Color.fromARGB(
                                                    255, 3, 10, 42)
                                                : Colors.grey,
                                            size: 25,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 5,
                                      child: ListTile(
                                        title: Text(
                                          data['name'] ?? 'Unnamed Ledger',
                                          style: TextStyle(
                                            fontWeight: FontWeight.normal,
                                            color: Colors.black,
                                          ),
                                        ),
                                        subtitle: Text(
                                          data['parentFolder'] ?? '',
                                          style: TextStyle(
                                            color: Colors.grey,
                                          ),
                                        ),
                                        onTap: () {
                                          setState(() {
                                            selectedLedgerId = doc.id;
                                            rightPaneMode =
                                                RightPaneMode.details;
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      )),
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
        await FirebaseFirestore.instance
            .collection('ledgers')
            .doc(ledgerId)
            .delete();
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

    final q = await FirebaseFirestore.instance
        .collection('groups')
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
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  )
                : null,
            title: Text(
              widget.selectedGroupName,
              style: AppWidget.boldTextFieldStyle(),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () {
                  setState(() => widget.parentState._showLedgerSearch =
                      !widget.parentState._showLedgerSearch);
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
                  foregroundColor: const Color.fromARGB(255, 45, 45, 45),
                ),
              ),
            ],
            backgroundColor: Colors.white,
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
                        color: Colors.white.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.08),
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
                                        color: const Color.fromARGB(
                                            255, 39, 39, 39)),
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
                                        color: const Color.fromARGB(
                                            255, 39, 39, 39)),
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
                                        color: const Color.fromARGB(
                                            255, 39, 39, 39)),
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
