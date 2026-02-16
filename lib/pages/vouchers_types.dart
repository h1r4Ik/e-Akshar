import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snakebar.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'package:jumping_dot/jumping_dot.dart';

class VoucherType extends StatefulWidget {
  const VoucherType({super.key});

  @override
  State<VoucherType> createState() => _VoucherTypeState();
}

enum RightPaneMode {
  empty,
  details,
  add,
  edit,
}

class _VoucherTypeState extends State<VoucherType> {
  String? selectedVoucherId;
  RightPaneMode rightPaneMode = RightPaneMode.empty;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Widget _buildRightPaneContent() {
    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: const EdgeInsets.all(20),
          child: _buildVoucherForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedVoucherId == null) return _emptyState();
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: const EdgeInsets.all(20),
          child: _buildVoucherForm(isEdit: true),
        );
      case RightPaneMode.details:
        if (selectedVoucherId == null) return _emptyState();
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('voucherTypes')
              .doc(selectedVoucherId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return  Center(
                  child: JumpingDots(
                color: Colors.grey,
                numberOfDots: 4,
                innerPadding: 4,
              ));
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _emptyState();
            }

            final Voucher = snapshot.data!.data() as Map<String, dynamic>;
            return Container(
              color: const Color(0xFFF8FAFF),
              padding: const EdgeInsets.all(50),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Voucher Details',
                      style: AppWidget.headerTextFieldStyle()),
                  const SizedBox(height: 20),
                  _buildDetailRow('Name', Voucher['name'] ?? 'N/A'),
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
                        label: const Text('Edit Voucher'),
                        style: ElevatedButton.styleFrom(
                          foregroundColor:
                              const Color.fromARGB(255, 37, 37, 37),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () => _deleteVoucher(selectedVoucherId!),
                        icon: const Icon(Iconsax.trash),
                        label: const Text('Delete'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color.fromARGB(196, 244, 67, 54),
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

  Widget _emptyState() {
    return Container(
      color: const Color(0xFFF8FAFF),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Iconsax.folder_2, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Select a Voucher to view details',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              color: const Color.fromARGB(255, 101, 101, 101), width: 0.5),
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

  Widget _buildVoucherForm({required bool isEdit}) {
    final nameController = TextEditingController();

    if (isEdit && selectedVoucherId != null) {
      // Load existing data for edit
      FirebaseFirestore.instance
          .collection('voucherTypes')
          .doc(selectedVoucherId)
          .get()
          .then((doc) {
        if (doc.exists) {
          final data = doc.data()!;
          nameController.text = data['name'] ?? '';
        }
      });
    }

    return StatefulBuilder(
      builder: (context, setFormState) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isEdit ? 'Edit Voucher Type' : 'Add New Voucher Type',
              style: AppWidget.headerTextFieldStyle()),
          const SizedBox(height: 20),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Voucher Type',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              ElevatedButton(
                onPressed: () => _saveVoucher(
                  nameController.text,
                  isEdit: isEdit,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A2D90),
                  foregroundColor: Colors.white,
                ),
                child: Text(isEdit ? 'Update Voucher' : 'Save Voucher'),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () {
                  setState(() {
                    rightPaneMode = RightPaneMode.empty;
                    selectedVoucherId = null;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Left Pane - Vouchers List
          Expanded(
            flex: 2,
            child: Container(
              color: Colors.white,
              child: Column(
                children: [
                  // Header with Add Button
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: Colors.grey, width: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Voucher Types',
                            style: AppWidget.boldTextFieldStyle()),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              rightPaneMode = RightPaneMode.add;
                              selectedVoucherId = null;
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

                  // Vouchers List
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('voucherTypes')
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
                                Icon(Iconsax.box_1,
                                    size: 48, color: Colors.grey),
                                SizedBox(height: 16),
                                Text('No voucher types found',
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
                            final isSelected = selectedVoucherId == doc.id;

                            return Container(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFE3F2FD)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF1A2D90)
                                      : Colors.grey.shade300,
                                  width: isSelected ? 1 : 1,
                                ),
                              ),
                              child: ListTile(
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        data['name'] ?? 'Unnamed Voucher',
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
                                  ],
                                ),
                                onTap: () {
                                  setState(() {
                                    selectedVoucherId = doc.id;
                                    rightPaneMode = RightPaneMode.details;
                                  });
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
            ),
          ),

          // Right Pane - Details/Form
          Expanded(
            flex: 3,
            child: _buildRightPaneContent(),
          ),
        ],
      ),
    );
  }

  Future<void> _saveVoucher(String name, {required bool isEdit}) async {
    if (name.trim().isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'Voucher name is required',
        type: SnackBarType.warning,
      );
      return;
    }

    try {
      final VoucherTypeData = {
        'name': name.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isEdit && selectedVoucherId != null) {
        await FirebaseFirestore.instance
            .collection('Vouchers')
            .doc(selectedVoucherId)
            .update(VoucherTypeData);
        CustomSnackBar.show(
          context,
          message: 'Voucher Updated Suceessfully',
          type: SnackBarType.warning,
        );
      } else {
        final docRef = await FirebaseFirestore.instance
            .collection('voucherTypes')
            .add(VoucherTypeData);

        // If has parent, update parent's subVouchers array
        CustomSnackBar.show(
          context,
          message: 'Voucher added successfully',
          type: SnackBarType.success,
        );
      }

      setState(() {
        rightPaneMode = RightPaneMode.empty;
        selectedVoucherId = null;
      });
    } catch (e) {
      CustomSnackBar.show(
        context,
        message: 'Error saving Voucher!',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _deleteVoucher(String voucherId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Voucher'),
        content: const Text('Are you sure you want to delete this voucher?'),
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
        // Remove from parent's subVouchers array first

        await FirebaseFirestore.instance
            .collection('voucherTypes')
            .doc(voucherId)
            .delete();
        setState(() {
          rightPaneMode = RightPaneMode.empty;
          selectedVoucherId = null;
        });
        CustomSnackBar.show(
          context,
          message: 'Voucher deleted successfully',
          type: SnackBarType.error,
        );
      } catch (e) {
        CustomSnackBar.show(
          context,
          message: 'Error deleting Voucher : $e',
          type: SnackBarType.error,
        );
      }
    }
  }
}
