import 'package:e_akshar/pages/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';

class SingleLedgerScreen extends StatefulWidget {
  final bool startWithAdd;
  const SingleLedgerScreen({super.key, this.startWithAdd = false});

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
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool _showLedgerSearch = false;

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
  void initState() {
    super.initState();
       if (widget.startWithAdd) {
      setState(() {
        rightPaneMode = RightPaneMode.add;
      });
    }
  }

  void _loadLedgerData(String ledgerId) async {
    if (_loadedLedgerId == ledgerId) return; // Already loaded
    if (_isLoadingLedgerData) return; // Prevent concurrent loads

    _isLoadingLedgerData = true;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('ledgers')
          .doc(ledgerId)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data()!;
        nameController.text = data['name'] ?? '';
        parentFolderController.text = data['parentFolder'] ?? '';
        addressController.text = data['address'] ?? '';
        cityController.text = data['city'] ?? '';
        stateController.text = data['state'] ?? '';
        billFormatController.text =  (data['billFormat']?.toString() ?? '1');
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
          color: const Color(0xFFF8FAFF),
          padding: isMobile()
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
          child: _buildLedgerForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedLedgerId == null) return _emptyState();
        //  FIXED: Load data once, not every rebuild

        return Container(
          color: const Color(0xFFF8FAFF),
          padding: isMobile()
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
              : const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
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
            return SingleChildScrollView(
              child: Container(
                color: const Color(0xFFF8FAFF),
                padding: isMobile()
                    ? const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
                    : const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isMobile())
                      Text(
                        'Ledger Details',
                        style: AppWidget.headerTextFieldStyle(),
                      ),
                    if (!isMobile()) const SizedBox(height: 20),
                    _buildDetailRow('Name', ledger['name'] ?? 'N/A'),
                    _buildDetailRow(
                        'Parent Folder', ledger['parentFolder'] ?? 'None'),
                    _buildDetailRow('Address', ledger['address'] ?? ''),
                    _buildDetailRow('City', ledger['city'] ?? ''),
                    _buildDetailRow('PIN', ledger['pin'] ?? ''),
                    _buildDetailRow('State', ledger['state'] ?? ''),
                    if(ledger['parentFolder'] == 'Sundry Creditors')_buildDetailRow('Format',  (ledger['billFormat']?.toString()?? '1')),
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
      decoration: const BoxDecoration(
        border: Border(
          bottom:
              BorderSide(color: Color.fromARGB(255, 180, 180, 180), width: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              '$label:',
              style: AppWidget.settingTextFieldStyle()
                  .copyWith(color: Colors.black),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppWidget.lightTextFieldStyle(),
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
                style: AppWidget.headerTextFieldStyle()),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('groups').snapshots(),
              builder: (context, snapshot) {
                final groups = snapshot.data?.docs ?? [];
                final groupNames =
                    [''] + groups.map((doc) => doc['name'] as String).toList();

                //  FIX: Ensure the selected value exists in items list
                // If selectedParentFolder is not in items, set it to ''

                return DropdownButtonFormField<String>(
                  initialValue: parentFolderController.text.isEmpty
                      ? ''
                      : parentFolderController
                          .text, //  Use the validated value
                  decoration: const InputDecoration(
                    labelText: 'Parent Folder (from groups)',
                    border: OutlineInputBorder(),
                  ),
                  items: groupNames
                      .map(
                        (name) => DropdownMenuItem<String>(
                          value: name,
                          child:
                              Text(name.isEmpty ? 'None (Root Level)' : name),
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
              decoration: const InputDecoration(
                labelText: 'Address',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 15),
            TextField(
              controller: cityController,
              decoration: const InputDecoration(
                labelText: 'City',
                border: OutlineInputBorder(),
              ),
              maxLines: 1,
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
              controller: stateController,
              decoration: const InputDecoration(
                labelText: 'State',
                border: OutlineInputBorder(),
              ),
            ),

            if(parentFolderController.text == 'Sundry Creditors')
              const SizedBox(height: 15),
            if(parentFolderController.text == 'Sundry Creditors')
            TextField(
              controller: billFormatController,
              decoration: const InputDecoration(
                labelText: 'Format (For Sundry Creditors Only)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: panItNoController,
              decoration: const InputDecoration(
                labelText: 'PAN / IT No.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: salesTaxNoController,
              decoration: const InputDecoration(
                labelText: 'GSTIN.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: bankAcNoController,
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
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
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
    });
  }

void clearFormFields(){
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
              title: const Text('Ledger Details'),
              backgroundColor: const Color.fromARGB(255, 255, 255, 255),
            ),
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildRightPaneContent(),
              ),
            ),
          ),
          Positioned(
            top: 30,
            right: 10,
            child: SizedBox(
              height: 40,
              width: isEdit || isAdd ? 45 : 90,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: const Color.fromARGB(255, 152, 152, 152),
                      width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(20),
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
                                    rightPaneMode = RightPaneMode.edit;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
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
                                onTap: () => _deleteLedger(selectedLedgerId!),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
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
                child: Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      Container(
                        margin: MediaQuery.of(context).size.width < 800
                            ? const EdgeInsets.only(top: 30)
                            : const EdgeInsets.all(0),
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey, width: 0.5),
                          ),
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
                            Text('Single Ledgers',
                                style: AppWidget.boldTextFieldStyle()),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.search),
                                  onPressed: () {
                                    setState(() =>
                                        _showLedgerSearch = !_showLedgerSearch);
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
                                  color: const Color.fromARGB(255, 45, 45, 45),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_showLedgerSearch)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextField(
                            controller: searchController,
                            onChanged: (value) {
                              setState(() {
                                searchQuery = value.toLowerCase();
                              });
                            },
                            decoration: InputDecoration(
                              hintText: 'Search ledgers',
                              border: OutlineInputBorder(
                                borderRadius: isMobile
                                    ? BorderRadius.circular(25)
                                    : BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      if (!_showLedgerSearch) SizedBox(height: 20),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('ledgers')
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
                            final filteredDocs =
                                snapshot.data!.docs.where((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final name =
                                  data['name']?.toString().toLowerCase() ?? '';
                              return name.contains(searchQuery);
                            }).toList();
                            return ListView.builder(
                              padding: EdgeInsets.only(top: 0, bottom: 20),
                              itemCount: filteredDocs.length,
                              itemBuilder: (context, index) {
                                final doc = filteredDocs[index];
                                final data = doc.data() as Map<String, dynamic>;
                                final isSelected = selectedLedgerId == doc.id;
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

  //  FIXED: Added groupPath computation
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
        'billFormat':int.tryParse(billFormat.trim()) ?? 1,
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
        await FirebaseFirestore.instance
            .collection('ledgers')
            .doc(selectedLedgerId)
            .update(data);
        CustomSnackBar.show(
          context,
          message: 'Ledger Updated Suceessfully',
          type: SnackBarType.warning,
        );
      } else {
        await FirebaseFirestore.instance.collection('ledgers').add(data);
        CustomSnackBar.show(
          context,
          message: 'Ledger added successfully',
          type: SnackBarType.success,
        );
      }
      setState(() {
        rightPaneMode = RightPaneMode.empty;
        selectedLedgerId = null;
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
