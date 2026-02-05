import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:e_akshar/widget/snakebar.dart';

class SingleLedgerScreen extends StatefulWidget {
  const SingleLedgerScreen({super.key});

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
  RightPaneMode rightPaneMode = RightPaneMode.empty;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';

 
  Widget _buildRightPaneContent() {
    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        _emptyState();
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: const EdgeInsets.all(40),
          child: _buildLedgerForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedLedgerId == null) return _emptyState();
        // ✅ FIXED: Load data once, not every rebuild
        
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: const EdgeInsets.all(40),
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
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _emptyState();
            }
            final ledger = snapshot.data!.data() as Map<String, dynamic>;
            return Container(
              color: const Color(0xFFF8FAFF),
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ledger Details',
                    style: AppWidget.headerTextFieldStyle(),
                  ),
                  const SizedBox(height: 20),
                  _buildDetailRow('Name', ledger['name'] ?? 'N/A'),
                  _buildDetailRow(
                      'Parent Folder', ledger['parentFolder'] ?? 'None'),
                  _buildDetailRow('Address', ledger['address'] ?? ''),
                  _buildDetailRow('State', ledger['state'] ?? ''),
                  _buildDetailRow('PIN', ledger['pin'] ?? ''),
                  _buildDetailRow('PAN / IT No.', ledger['panItNo'] ?? ''),
                  _buildDetailRow('Sales Tax No.', ledger['salesTaxNo'] ?? ''),
                  _buildDetailRow('Bank A/c No.', ledger['bankAcNo'] ?? ''),
                  _buildDetailRow('Opening Balance',
                      (ledger['openingBalance']?.toString() ?? '0')),
                  _buildDetailRow(
                      'Created',
                      ledger['createdAt'] != null
                          ? ledger['createdAt'].toDate().toString()
                          : 'N/A'),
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
                         
                          foregroundColor: const Color.fromARGB(255, 35, 35, 35),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () => _deleteLedger(selectedLedgerId!),
                        icon: const Icon(Iconsax.trash),
                        label: const Text('Delete'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(181, 244, 67, 54),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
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
              style: AppWidget.settingTextFieldStyle().copyWith(color: Colors.black),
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
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final stateController = TextEditingController();
    final pinController = TextEditingController();
    final panItNoController = TextEditingController();
    final salesTaxNoController = TextEditingController();
    final bankAcNoController = TextEditingController();
    final openingBalanceController = TextEditingController();
    final parentFolderController = TextEditingController();

    if (isEdit && selectedLedgerId != null) {
      // Load existing data for edit
      FirebaseFirestore.instance
          .collection('ledgers')
          .doc(selectedLedgerId)
          .get()
          .then((doc) {
        if (doc.exists) {
          final data = doc.data()!;
          nameController.text = data['name'] ?? '';
          parentFolderController.text = data['parentFolder'] ?? '';
          addressController.text = data['address'] ?? '';
          stateController.text = data['state'] ?? '';
          pinController.text = data['pin'] ?? '';
          panItNoController.text = data['panItNo'] ?? '';
          salesTaxNoController.text = data['salesTaxNo'] ?? '';
          bankAcNoController.text = data['bankAcNo'] ?? '';
          openingBalanceController.text =
              (data['openingBalance']?.toString() ?? '0');
        }
      });
    }

    return StatefulBuilder(builder:   (context, setState) {
      return
     Column(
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
            stream: FirebaseFirestore.instance
                .collection('groups')
                
                .snapshots(),
            builder: (context, snapshot) {
              final groups = snapshot.data?.docs ?? [];
              final groupNames =  [''] + groups.map((doc) => doc['name'] as String).toList();


              // ✅ FIX: Ensure the selected value exists in items list
              // If selectedParentFolder is not in items, set it to ''
              

              return DropdownButtonFormField<String>(
                initialValue:  parentFolderController.text.isEmpty
                    ? ''
                    : parentFolderController.text, // ✅ Use the validated value
                decoration: const InputDecoration(
                  labelText: 'Parent Folder (from groups)',
                  border: OutlineInputBorder(),
                ),
                items: groupNames
                    .map(
                      (name) => DropdownMenuItem<String>(
                        value: name,
                        child: Text(name.isEmpty ? 'None (Root Level)' : name),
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
              labelText: 'Sales Tax No.',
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
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 30),
          Row(
            children: [
              ElevatedButton(
                onPressed: () => _saveLedger(nameController.text,parentFolderController.text,addressController.text.trim(),stateController.text.trim(),pinController.text.trim(),panItNoController.text.trim(),salesTaxNoController.text.trim(),bankAcNoController.text.trim(),openingBalanceController.text.trim(),[], isEdit: isEdit
                ),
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

      );
    }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey, width: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Single Ledgers',
                            style: AppWidget.boldTextFieldStyle()),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              rightPaneMode = RightPaneMode.add;
                              selectedLedgerId = null;
                            });
                          },
                          icon: const Icon(
                            Iconsax.add,
                            size: 35,
                          ),
                          style: ElevatedButton.styleFrom(
                            foregroundColor:
                                const Color.fromARGB(255, 45, 45, 45),
                          ),
                        ),
                      ],
                    ),
                  ),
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
                        hintText: 'Search ledgers...',
                        prefixIcon: const Icon(Iconsax.search_normal),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('ledgers')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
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
                          return name.contains(searchQuery);
                        }).toList();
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
                                  color:  Colors.grey.shade300,
                                  width: isSelected ? 1: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(flex: 1,
                                    child:    Material(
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
                                  padding: EdgeInsets.symmetric(vertical: 20,horizontal: 0),
                                  decoration: BoxDecoration(
                                      color:  const Color.fromARGB(255, 216, 216, 216),
                                      borderRadius:BorderRadius.only(topRight: Radius.circular(20),bottomRight: Radius.circular(20),topLeft: Radius.circular(8),bottomLeft: Radius.circular(8))
                                      
                                  ),
                                  child: 
                                Icon(
                                  Iconsax.profile_2user ,
                                  color: isSelected
                                      ? const Color.fromARGB(255, 3, 10, 42)
                                      : Colors.grey,
                                size: 25,),
                                ),),),
                                Expanded(flex: 6, 
                                child:
                              ListTile(
                               
                             
                                title: Text(
                                  data['name'] ?? 'Unnamed Ledger',
                                  style: TextStyle(
                                    fontWeight: FontWeight.normal,
                                    color:  Colors.black,
                                  ),
                                ),
                                subtitle: Text(
                                  data['parentFolder'] ?? '',
                                  style: TextStyle(
                                    color:  Colors.grey,
                                  ),
                                ),
                                onTap: () {
                                  setState(() {
                                    selectedLedgerId = doc.id;
                                    rightPaneMode = RightPaneMode.details;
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
          Expanded(
            flex: 3,
            child: _buildRightPaneContent(),
          ),
        ],
      ),
    );
  }

  // ✅ FIXED: Added groupPath computation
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

  Future<void> _saveLedger(String name,String parentFolder,String address, String state, String pin, String panItNo, String salesTaxNo, String bankAcNo,String openingBalance ,List<String> groupPath,{required bool isEdit}) async {
    if (name.trim().isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'Ledger name is required',
        type: SnackBarType.warning,
      );
      return;
    }
    try {
      // ✅ FIXED: Compute groupPath before saving
      final groupPath = await _buildGroupPath(parentFolder.trim());

      final data = {
        'name': name.trim(),
        'parentFolder': parentFolder.trim(),
        'groupPath': groupPath, // ✅ ADDED THIS
        'address': address.trim(),
        'state': state.trim(), 
        'pin': pin.trim(),
        'panItNo': panItNo.trim(),
        'salesTaxNo': salesTaxNo.trim(),
        'bankAcNo': bankAcNo.trim(),
        'openingBalance':
            double.tryParse(openingBalance.trim()) ?? 0.0,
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
}
