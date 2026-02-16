import 'package:e_akshar/pages/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snakebar.dart';
import 'package:jumping_dot/jumping_dot.dart';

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
  final TextEditingController stateController = TextEditingController();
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
    stateController.dispose();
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
    stateController.clear();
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
    stateController.text = data['state'] ?? '';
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
                    ? const EdgeInsets.symmetric(horizontal: 20, vertical: 30)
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
                        'Parent Folder', ledger['parentFolder'] ?? 'N/A'),
                    _buildDetailRow('Address', ledger['address'] ?? 'N/A'),
                    _buildDetailRow('State', ledger['state'] ?? 'N/A'),
                    _buildDetailRow('PIN', ledger['pin'] ?? 'N/A'),
                    _buildDetailRow('PAN/IT No.', ledger['panItNo'] ?? 'N/A'),
                    _buildDetailRow(
                        'Sales Tax No.', ledger['salesTaxNo'] ?? 'N/A'),
                    _buildDetailRow(
                        'Bank A/c No.', ledger['bankAcNo'] ?? 'N/A'),
                    _buildDetailRow('Opening Balance',
                        ledger['openingBalance']?.toString() ?? '0'),
                    _buildDetailRow('MSME Reg. No.', ledger['msme'] ?? 'N/A'),
                    _buildDetailRow('Contact', ledger['contact'] ?? 'N/A'),
                    _buildDetailRow('Email', ledger['email'] ?? 'N/A'),
                    _buildDetailRow('Created',
                        ledger['createdAt']?.toDate().toString() ?? 'N/A'),
                    const SizedBox(height: 30),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              rightPaneMode = RightPaneMode.edit;
                            });
                          },
                          icon: const Icon(Iconsax.edit),
                          label: const Text('Edit Ledger'),
                          style: ElevatedButton.styleFrom(
                            foregroundColor:
                                const Color.fromARGB(255, 43, 43, 43),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: () => _deleteLedger(selectedLedgerId!),
                          icon: const Icon(Iconsax.trash),
                          label: const Text('Delete'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color.fromARGB(181, 244, 67, 54),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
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
              labelText: 'Name *',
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
              labelText: 'Sales Tax No.',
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
          const SizedBox(height: 30),
          Row(
            children: [
              ElevatedButton(
                onPressed: () => _saveLedger(isEdit: isEdit),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A2D90),
                  foregroundColor: Colors.white,
                ),
                child: Text(isEdit ? 'Update Ledger' : 'Save Ledger'),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () {
                  setState(() {
                    rightPaneMode = RightPaneMode.empty;
                    selectedLedgerId = null;
                  });
                },
                child: const Text('Cancel'),
              ),
            ],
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

    return Scaffold(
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
                          bottom: BorderSide(color: Colors.grey, width: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (MediaQuery.of(context).size.width < 800)
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios),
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
                                setState(
                                    () => _showGroupSearch = !_showGroupSearch);
                              },
                            ),
                            IconButton(
                              onPressed: selectedGroupName == null
                                  ? null
                                  : () {
                                      final isMobile =
                                          MediaQuery.of(context).size.width <=
                                              800;
                                      if (isMobile) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                _RightPaneScreen(
                                              selectedGroupName:
                                                  selectedGroupName!,
                                              parentState: this,
                                            ),
                                          ),
                                        );
                                      } else {
                                        setState(() {
                                          rightPaneMode = RightPaneMode.add;
                                          selectedLedgerId = null;
                                          // default parent folder to currently selected group
                                          selectedParentFolder =
                                              selectedGroupName;
                                          _clearForm(preserveParent: true);
                                        });
                                      }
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
                          hintText: 'Search groups...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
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

                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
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

                        final filteredDocs = snapshot.data!.docs.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final name =
                              data['name']?.toString().toLowerCase() ?? '';
                          return name.contains(groupSearchQuery);
                        }).toList();

                        return ListView.builder(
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
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color.fromARGB(130, 227, 242, 253)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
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
                                      borderRadius: BorderRadius.only(
                                          topRight: Radius.circular(20),
                                          bottomRight: Radius.circular(20),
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
                                            borderRadius: BorderRadius.only(
                                                topRight: Radius.circular(20),
                                                bottomRight:
                                                    Radius.circular(20),
                                                topLeft: Radius.circular(8),
                                                bottomLeft:
                                                    Radius.circular(8))),
                                        child: Icon(
                                          hasParent
                                              ? Iconsax.folder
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
                                                fontWeight: FontWeight.normal,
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
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 5,
                                                        vertical: 5),
                                                decoration: BoxDecoration(
                                                  color: const Color.fromARGB(
                                                      255, 216, 216, 216),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  '+$subGroupsCount',
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    color: Color.fromARGB(
                                                        255, 39, 39, 39),
                                                    fontWeight: FontWeight.bold,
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
                                          rightPaneMode = RightPaneMode.empty;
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
                  hintText: 'Search ledgers...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          // Ledger List or Details/Form
          if (!_showLedgerSearch)
            SizedBox(
              height: 20,
            ),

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
                            itemCount: filteredDocs.length,
                            itemBuilder: (context, index) {
                              final doc = filteredDocs[index];
                              final data = doc.data() as Map<String, dynamic>;
                              final isSelected = selectedLedgerId == doc.id;

                              return Container(
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color.fromARGB(130, 227, 242, 253)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(8),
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
                                        borderRadius: BorderRadius.only(
                                            topRight: Radius.circular(20),
                                            bottomRight: Radius.circular(20),
                                            topLeft: Radius.circular(8),
                                            bottomLeft: Radius.circular(8)),
                                        shadowColor: Colors.black,
                                        child: Container(
                                          margin: EdgeInsets.all(0),
                                          padding: EdgeInsets.symmetric(
                                              vertical: 20, horizontal: 0),
                                          decoration: BoxDecoration(
                                              color: const Color.fromARGB(
                                                  255, 216, 216, 216),
                                              borderRadius: BorderRadius.only(
                                                  topRight: Radius.circular(20),
                                                  bottomRight:
                                                      Radius.circular(20),
                                                  topLeft: Radius.circular(8),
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
                                    isMobile()?
                                       Expanded(
                                      flex: 5,
                                      child: ListTile(
                                        title: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                data['name'] ??
                                                    'Unnamed Ledger',
                                                style: TextStyle(
                                                  fontWeight: isSelected
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                  color: isSelected
                                                      ? const Color(0xFF1A2D90)
                                                      : Colors.black,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              margin: const EdgeInsets.only(
                                                  left: 100),
                                              child: Text(
                                                  'Balance: ${data['openingBalance']?.toString() ?? '0'}',
                                                  style: AppWidget
                                                          .lightTextFieldStyle()
                                                      .copyWith(
                                                    fontSize: 12,
                                                    color: isSelected
                                                        ? const Color(
                                                            0xFF1A2D90)
                                                        : Colors.black,
                                                  )),
                                            ),
                                          ],
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              data['parentFolder'] ?? '',
                                              style: TextStyle(
                                                color: isSelected
                                                    ? const Color(0xFF1A2D90)
                                                        .withOpacity(0.7)
                                                    : Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                        onTap: () {
                                          setState(() {
                                            selectedLedgerId = doc.id;
                                            rightPaneMode =
                                                RightPaneMode.details;
                                          });
                                        },
                                      ),
                                    ):
                                 
                                  
                                    Expanded(
                                      flex: 8,
                                      child: ListTile(
                                        title: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                data['name'] ??
                                                    'Unnamed Ledger',
                                                style: TextStyle(
                                                  fontWeight: isSelected
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                  color: isSelected
                                                      ? const Color(0xFF1A2D90)
                                                      : Colors.black,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              margin: const EdgeInsets.only(
                                                  left: 100),
                                              child: Text(
                                                  'Balance: ${data['openingBalance']?.toString() ?? '0'}',
                                                  style: AppWidget
                                                          .lightTextFieldStyle()
                                                      .copyWith(
                                                    fontSize: 12,
                                                    color: isSelected
                                                        ? const Color(
                                                            0xFF1A2D90)
                                                        : Colors.black,
                                                  )),
                                            ),
                                          ],
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              data['parentFolder'] ?? '',
                                              style: TextStyle(
                                                color: isSelected
                                                    ? const Color(0xFF1A2D90)
                                                        .withOpacity(0.7)
                                                    : Colors.grey,
                                              ),
                                            ),
                                          ],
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
    return Scaffold(
      appBar: AppBar(
        leading: isMobile
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios),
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
    );
  }
}
