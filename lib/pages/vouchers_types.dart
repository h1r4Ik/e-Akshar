import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';

import 'package:jumping_dot/jumping_dot.dart';
import 'dart:async';

import 'package:e_akshar/widget/shimmer_skeleton.dart';
import 'package:e_akshar/providers/account_provider.dart';

enum RightPaneMode { empty, details, add, edit }

class VoucherType extends StatefulWidget {
  final bool startWithAdd;
  const VoucherType({super.key, this.startWithAdd = false});

  @override
  State<VoucherType> createState() => _VoucherTypeState();
}

class _VoucherTypeState extends State<VoucherType> {
  String? selectedVoucherId;
  String? _loadedVoucherId;
  bool _isLoadingVoucherData = false;
  static const String _defaultAccountId = 'akshar_depo';
 
  RightPaneMode rightPaneMode = RightPaneMode.empty;
  String _accountId = _defaultAccountId;

  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool _showVoucherSearch = false;
  late FocusNode _searchFocusNode;
  Stream<QuerySnapshot>? _voucherStreamSubscription;
  // form controller
  final TextEditingController nameController = TextEditingController();
 
  DocumentReference<Map<String, dynamic>> get _accountRef =>
      FirebaseFirestore.instance.collection('accounts').doc(_accountId);

  CollectionReference<Map<String, dynamic>> _accountCollection(
    String collectionName,
  ) {
    return _accountRef.collection(collectionName);
  }
 
  @override
  void initState() {
    super.initState();
    if (widget.startWithAdd) {
      setState(() {
        rightPaneMode = RightPaneMode.add;
      });
    }
    _searchFocusNode = FocusNode();
    _voucherStreamSubscription = _accountCollection('voucherTypes')
        .snapshots();
  }
  bool get _isMobile => MediaQuery.of(context).size.width <= 800;

  void _loadVoucherData(String id) async {
    if (_loadedVoucherId == id) return;
    if (_isLoadingVoucherData) return;

    _isLoadingVoucherData = true;
    try {
      final doc = await _accountCollection('voucherTypes')
          .doc(id)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data()!;
        nameController.text = data['name'] ?? '';

        setState(() {
          _loadedVoucherId = id;
          _isLoadingVoucherData = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading voucher: $e');
      _isLoadingVoucherData = false;
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    _searchFocusNode.dispose();
    nameController.dispose();
    _voucherStreamSubscription = null;
    super.dispose();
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


  void _clearFormFields() {
    nameController.clear();
    selectedVoucherId = null;
    _loadedVoucherId = null;
  }

  Widget _emptyState() {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Iconsax.folder_2, size: 64, color:Theme.of(context).iconTheme.color),
            const SizedBox(height: 16),
            Text(
              'Select a voucher to view details',
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyLarge?.color,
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
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color.fromARGB(255, 180, 180, 180),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              '$label:',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium,
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherForm({required bool isEdit}) {
    if (isEdit &&
        selectedVoucherId != null &&
        _loadedVoucherId != selectedVoucherId &&
        !_isLoadingVoucherData) {
      _loadVoucherData(selectedVoucherId!);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEdit ? 'Edit Voucher Type' : 'Add New Voucher Type',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: nameController,
                           style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

          decoration: const InputDecoration(
            labelText: 'Voucher Type',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildRightPaneContent() {
    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        return Container(
          color:Theme.of(context).scaffoldBackgroundColor,
          padding: const EdgeInsets.all(20),
          child: _buildVoucherForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedVoucherId == null) return _emptyState();
        return Container(
          color:Theme.of(context).scaffoldBackgroundColor,
          padding: const EdgeInsets.all(20),
          child: _buildVoucherForm(isEdit: true),
        );
      case RightPaneMode.details:
        if (selectedVoucherId == null) return _emptyState();
        return StreamBuilder<QuerySnapshot>(
          stream: _accountCollection('voucherTypes')
              .where(FieldPath.documentId, isEqualTo: selectedVoucherId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: 6,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        ShimmerCircle(size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShimmerSkeleton.rect(height: 12),
                              const SizedBox(height: 8),
                              ShimmerSkeleton.rect(height: 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _emptyState();
            }

            final isMobile = MediaQuery.of(context).size.width <= 800;
            final voucher = snapshot.data!.docs.first.data() as Map<String, dynamic>;

            return Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              padding: isMobile
                  ? const EdgeInsets.symmetric(horizontal: 5, vertical: 5)
                  : const EdgeInsets.all(30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMobile)
                    Text(
                      'Voucher Details',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  const SizedBox(height: 20),
                  _buildDetailRow('Name', voucher['name'] ?? 'N/A'),
                  _buildDetailRow(
                    'Created',
                    voucher['createdAt']?.toDate().toString() ?? 'N/A',
                  ),
                ],
              ),
            );
          },
        );
    }
  }

  Widget _buildVoucherList() {
  return StreamBuilder<QuerySnapshot>(
    stream: _voucherStreamSubscription,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: 6,
          itemBuilder: (context, index) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  ShimmerCircle(size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerSkeleton.rect(height: 12),
                        const SizedBox(height: 8),
                        ShimmerSkeleton.rect(height: 10),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }

      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Iconsax.box_1, size: 48, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No voucher types found',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        );
      }

      final filteredDocs = snapshot.data!.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final name = data['name']?.toString().toLowerCase() ?? '';
        return name.contains(searchQuery);
      }).toList();

      if (filteredDocs.isEmpty) {
        return const Center(
          child: Text(
            'No matching voucher types',
            style: TextStyle(color: Colors.grey),
          ),
        );
      }

      return 
      ListView(
        padding: const EdgeInsets.only(top: 20, bottom: 20),
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor.withAlpha(150),
              borderRadius: BorderRadius.circular(25),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: filteredDocs.length,
              itemBuilder: (context, index) {
                final doc = filteredDocs[index];
                final data = doc.data() as Map<String, dynamic>;
                final isSelected = selectedVoucherId == doc.id;
                final isFirstItem = index == 0;
                final isLastItem = index == filteredDocs.length - 1;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Theme.of(context)
                            .secondaryHeaderColor
                            .withAlpha(50)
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
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    title: Text(
                      data['name'] ?? 'Unnamed Voucher',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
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
            ),
          ),
        ],
      );
    },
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
      final voucherTypeData = {
        'name': name.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isEdit && selectedVoucherId != null) {
        await _accountCollection('voucherTypes')
            .doc(selectedVoucherId)
            .update(voucherTypeData);

        CustomSnackBar.show(
          context,
          message: 'Voucher updated successfully',
          type: SnackBarType.success,
        );
      } else {
        await _accountCollection('voucherTypes').add({
          ...voucherTypeData,
          'createdAt': FieldValue.serverTimestamp(),
        });

        CustomSnackBar.show(
          context,
          message: 'Voucher added successfully',
          type: SnackBarType.success,
        );
      }

      _clearFormFields();

      if (mounted) {
        setState(() {
          rightPaneMode = RightPaneMode.empty;
        });
      }
    } catch (e) {
      CustomSnackBar.show(
        context,
        message: 'Error saving voucher!',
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
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _accountCollection('voucherTypes')
            .doc(voucherId)
            .delete();

        if (mounted) {
          setState(() {
            rightPaneMode = RightPaneMode.empty;
            selectedVoucherId = null;
          });
        }

        CustomSnackBar.show(
          context,
          message: 'Voucher deleted successfully',
          type: SnackBarType.error,
        );
      } catch (e) {
        CustomSnackBar.show(
          context,
          message: 'Error deleting voucher: $e',
          type: SnackBarType.error,
        );
      }
    }
  }

  Widget _buildDesktopTopActions(bool isEdit, bool isAdd) {
    if (selectedVoucherId == null && rightPaneMode != RightPaneMode.add) {
      return const SizedBox.shrink();
    }

    return Positioned(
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
              width: 1,
            ),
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
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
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
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: const BoxDecoration(
                            border: Border(
                              right: BorderSide(
                                width: 1,
                                color: Color.fromARGB(255, 152, 152, 152),
                              ),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 15,
                              color: Color.fromARGB(255, 39, 39, 39),
                            ),
                          ),
                        ),
                      ),
                    if (isEdit || isAdd)
                      GestureDetector(
                        onTap: () =>
                            _saveVoucher(nameController.text, isEdit: isEdit),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          child: const Text(
                            'Save',
                            style: TextStyle(
                              fontSize: 15,
                              color: Color.fromARGB(255, 39, 39, 39),
                            ),
                          ),
                        ),
                      ),
                    if (!isEdit && !isAdd)
                      GestureDetector(
                        onTap: () => _deleteVoucher(selectedVoucherId!),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          child: const Text(
                            'Delete',
                            style: TextStyle(
                              fontSize: 15,
                              color: Color.fromARGB(255, 39, 39, 39),
                            ),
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
    );
  }

  Widget _buildMobileTopActions(bool isEdit, bool isAdd) {
    if (selectedVoucherId == null && rightPaneMode != RightPaneMode.add) {
      return const SizedBox.shrink();
    }

    return Positioned(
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
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isEdit || isAdd)
                      GestureDetector(
                        onTap: () =>
                            _saveVoucher(nameController.text, isEdit: isEdit),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.save,
                            size: 20,
                            color: Color.fromARGB(255, 39, 39, 39),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: const BoxDecoration(
                            border: Border(
                              right: BorderSide(
                                width: 1,
                                color: Color.fromARGB(255, 152, 152, 152),
                              ),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.edit,
                            size: 20,
                            color: Color.fromARGB(255, 39, 39, 39),
                          ),
                        ),
                      ),
                    if (!isEdit && !isAdd)
                      GestureDetector(
                        onTap: () => _deleteVoucher(selectedVoucherId!),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.delete,
                            size: 20,
                            color: Color.fromARGB(255, 39, 39, 39),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = _isMobile;
    final isEdit = rightPaneMode == RightPaneMode.edit;
    final isAdd = rightPaneMode == RightPaneMode.add;

    // Mobile: full-screen detail/add/edit like SingleGroup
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
                    selectedVoucherId = null;
                    _loadedVoucherId = null;
                  });
                },
              ),
              title: Text('Voucher Details',style: TextStyle(color: Theme.of(context).appBarTheme.titleTextStyle?.color),),
              backgroundColor:Theme.of(context).appBarTheme.backgroundColor,
              
            ),
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildRightPaneContent(),
              ),
            ),
          ),
          _buildMobileTopActions(isEdit, isAdd),
        ],
      );
    }

    // Mobile main list view, or desktop main layout
    if (isMobile) {
      return Scaffold(
          appBar: AppBar(
            title: _showVoucherSearch
                ? TextField(
                    controller: searchController,
                    focusNode: _searchFocusNode,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface,fontSize: 17),
                    decoration: InputDecoration(
                      hintText: 'Search voucher type',
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      
                    ),
                    onChanged: (value) => setState(() => searchQuery = value.toLowerCase()),
                  )
                : const Text('Voucher Types'),
            actions: [
              IconButton(
                icon: Icon(_showVoucherSearch ? Icons.close : Icons.search),
                onPressed: () {
                  final willShow = !_showVoucherSearch;
                  setState(() {
                    _showVoucherSearch = willShow;
                    if (!willShow) {
                      searchController.clear();
                      searchQuery = '';
                    }
                  });
                  if (willShow) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _searchFocusNode.requestFocus();
                    });
                  } else {
                    _searchFocusNode.unfocus();
                  }
                },
              ),
              IconButton(
                onPressed: () {
                  _clearFormFields();
                  setState(() {
                    rightPaneMode = RightPaneMode.add;
                  });
                },
                icon:  Icon(Iconsax.add,color:Theme.of(context).iconTheme.color,),
              ),
            ],
          ),
        body: Column(
          children: [
                    
            Expanded(child: _buildVoucherList()),
          ],
        ),
      );
    }

    // Desktop layout with left list and right pane
    return Stack(
      children: [
        Scaffold(
          body: Row(
            children: [
              Expanded(
                flex: 2,
                child:   Container(
                  decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                    border: Border(
                      right: BorderSide(
                        color: Theme.of(context).dividerColor.withAlpha(100),
                        width: 2,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey, width: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Voucher Types',
                                                           style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)
,
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.search),
                                  onPressed: () {
                                    setState(() => _showVoucherSearch =
                                        !_showVoucherSearch);
                                  },
                                ),
                                IconButton(
                                  onPressed: () {
                                    _clearFormFields();
                                    setState(() {
                                      rightPaneMode = RightPaneMode.add;
                                    });
                                  },
                                  icon:  Icon(
                                    Iconsax.add,
                                    size: 28,
                                    color:Theme.of(context).iconTheme.color,
                                  ),
                                  color: const Color.fromARGB(255, 45, 45, 45),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_showVoucherSearch)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: TextField(
                            controller: searchController,
                                    style: TextStyle(color: Theme.of(context).colorScheme.primary),

                            onChanged: (value) {
                              setState(() {
                                searchQuery = value.toLowerCase();
                              });
                            },
                            decoration: InputDecoration(
                              hintText: 'Search voucher type',
                              border: OutlineInputBorder(
                                borderRadius: _isMobile
                                    ? BorderRadius.circular(25)
                                    : BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      if (!_showVoucherSearch) const SizedBox(height: 20),
                      Expanded(child: _buildVoucherList()),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: _buildRightPaneContent(),
              ),
            ],
          ),
        ),
        _buildDesktopTopActions(isEdit, isAdd),
      ],
    );
  }
}
