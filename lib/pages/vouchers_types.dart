import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';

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
  TextEditingController nameController = TextEditingController();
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
       ],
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
                  SizedBox(height: 10),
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
                                    ?const Color.fromARGB(130, 227, 242, 253)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color.fromARGB(255, 25, 25, 25)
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
                                    
                                          color: isSelected
                                              ? const Color.fromARGB(255, 34, 34, 34)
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
    ),
      if(selectedVoucherId != null || rightPaneMode == RightPaneMode.add)
           Positioned(
            top: 10,
                 right: 20,
                  child: 
                    SizedBox(
                                height: 40,
                                width: isEdit || isAdd ? 80 : 165,

                                child: 
                               Container(
                   decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color.fromARGB(255, 152, 152, 152), width: 1),
                   ),
             
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white.withOpacity(0.2)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 16,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),child:

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                    
                                  children: [
                                    if(!isEdit && !isAdd)
                                    GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          rightPaneMode = RightPaneMode.edit;
                                        });
                                      },
                                      child:
                                    Container(
                                     padding: EdgeInsets.symmetric(horizontal: 20),
                                     decoration: BoxDecoration(
                                      border: Border(right: BorderSide(
                                        width: 1,
                                        color: const Color.fromARGB(255, 152, 152, 152),
                                        
                                      ),),),
                                      child:  Row(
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
                    if(isEdit || isAdd) 
                      GestureDetector(
                          onTap: () => _saveVoucher(
                              nameController.text,
                               isEdit: isEdit,
                              ),
                          child:
                        Container(
                           padding: EdgeInsets.symmetric(horizontal: 20),
                         
                          child:  Row(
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
                          
                  if(!isEdit && !isAdd)
                     GestureDetector(
                          onTap: () =>_deleteVoucher(selectedVoucherId!),
                          child:
                        Container(
                           padding: EdgeInsets.symmetric(horizontal: 20),
                         
                          child:  Row(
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
                                
               ], ),
                              )
                            
                ),
                ),
                ),
                    ),
                ),
        
   
],);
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
