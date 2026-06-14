import 'package:e_akshar/pages/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/services/app_notification_service.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:e_akshar/providers/account_provider.dart';
import 'dart:async';


class MultipleGroup extends StatefulWidget {
  final String? initialGroupId;
  const MultipleGroup({super.key, this.initialGroupId});

  @override
  State<MultipleGroup> createState() => _MultipleGroupState();
}

enum RightPaneMode {
  empty,
  details,
  add,
  edit,
}

class _MultipleGroupState extends State<MultipleGroup> {
  String? selectedGroupId;
  String? _loadedGroupId; // Track which group data was loaded
  bool _isLoadingGroupData = false;
  RightPaneMode rightPaneMode = RightPaneMode.empty;
  Map<String, dynamic>? _loadedGroupData;
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool _showGroupSearch = false;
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
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController typeController = TextEditingController();
  final TextEditingController parentController = TextEditingController();
  List<String> subGroups = [];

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
    _searchFocusNode = FocusNode();
    if (widget.initialGroupId != null && widget.initialGroupId!.isNotEmpty) {
      selectedGroupId = widget.initialGroupId;
      rightPaneMode = RightPaneMode.details;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && selectedGroupId != null) {
          _loadGroupData(selectedGroupId!);
        }
      });
    }
  }

  void _loadGroupData(String groupId) async {
    if (_loadedGroupId == groupId) return; // Already loaded
    if (_isLoadingGroupData) return; // Prevent concurrent loads

    _isLoadingGroupData = true;
    try {
      final doc = await _accountCollection('groups')
          .doc(groupId)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data()!;
        _loadedGroupData = Map<String, dynamic>.from(data);
        nameController.text = data['name'] ?? '';
        descriptionController.text = data['description'] ?? '';
        typeController.text = data['type'] ?? '';
        parentController.text = data['parentGroup'] ?? '';

        setState(() {
          _loadedGroupId = groupId;
          _isLoadingGroupData = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading group: $e');
      _isLoadingGroupData = false;
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    searchController.dispose();
    nameController.dispose();
    descriptionController.dispose();
    typeController.dispose();
    parentController.dispose();
    super.dispose();
  }

  MapEntry<String, String> _changedGroupField(
      Map<String, dynamic> before, Map<String, dynamic> after) {
    final trackedFields = <MapEntry<String, String>>[
      const MapEntry('name', 'Group name'),
      const MapEntry('description', 'Description'),
      const MapEntry('type', 'Group type'),
      const MapEntry('parentGroup', 'Parent group'),
      const MapEntry('subGroups', 'Sub groups'),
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
    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        return Container(
                   color:Theme.of(context).scaffoldBackgroundColor,

          padding: const EdgeInsets.all(40),
          child: _buildGroupForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedGroupId == null) return _emptyState();
        final isMobile = MediaQuery.of(context).size.width <= 800;
        return Container(
          color:Theme.of(context).scaffoldBackgroundColor,
          padding: isMobile
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
              : const EdgeInsets.all(40),
          child: _buildGroupForm(isEdit: true),
        );
      case RightPaneMode.details:
        if (selectedGroupId == null) return _emptyState();
        return StreamBuilder<DocumentSnapshot>(
          stream: _accountCollection('groups')
              .doc(selectedGroupId)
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
            final isMobile = MediaQuery.of(context).size.width <= 800;

            final group = snapshot.data!.data() as Map<String, dynamic>;

            return SingleChildScrollView(
              child: Container(
                color:Theme.of(context).scaffoldBackgroundColor,
                padding: const EdgeInsets.all(30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    !isMobile
                        ? Text('Group Details',
                            style: Theme.of(context).textTheme.titleMedium)
                        : Container(),
                    const SizedBox(height: 20),
                    _buildDetailRow('Name', group['name'] ?? 'N/A'),
                    _buildDetailRow(
                        'Description', group['description'] ?? 'N/A'),
                    _buildDetailRow('Type', group['type'] ?? 'N/A'),
                    _buildDetailRow('Parent Group', group['parentGroup'] ?? ''),
                    _buildDetailRow('Sub Groups',
                        group['subGroups']?.length.toString() ?? '0'),
                    if ((group['subGroups']?.length ?? 0) > 0)
                      SizedBox(height: 20),
                    if ((group['subGroups']?.length ?? 0) > 0)
                      SizedBox(
                        height: 200,
                        child: StreamBuilder<QuerySnapshot>(
                          stream: _accountCollection('groups')
                              .where('category', isEqualTo: 'multiple')
                              .where('parentGroup',
                                  isEqualTo: group['name'] ?? '')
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
                              return name.contains(searchQuery);
                            }).toList();

                            return ListView.builder(
                              padding: EdgeInsets.only(top: 0, bottom: 20),
                              itemCount: filteredDocs.length,
                              itemBuilder: (context, index) {
                                final doc = filteredDocs[index];
                                final data = doc.data() as Map<String, dynamic>;
                                final isSelected = selectedGroupId == doc.id;
                                final subGroupsCount =
                                    data['subGroups']?.length ?? 0;

                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ?Theme.of(context).secondaryHeaderColor
                                        :Theme.of(context).scaffoldBackgroundColor,
                                    borderRadius: isMobile
                                        ? BorderRadius.circular(25)
                                        : BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Theme.of(context).secondaryHeaderColor,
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
                                                vertical: 20, horizontal: 0),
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
                                                  data['name'] ??
                                                      'Unnamed Group',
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
                                          subtitle: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                data['type'] ?? 'No',
                                                style: TextStyle(
                                                  color: const Color.fromARGB(
                                                      255, 87, 87, 87),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                          onTap: () {
                                            setState(() {
                                              selectedGroupId = doc.id;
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
                    _buildDetailRow('Created',
                        group['createdAt']?.toDate().toString() ?? 'N/A'),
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
                    .titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupForm({required bool isEdit}) {
    if (isEdit &&
        selectedGroupId != null &&
        _loadedGroupId != selectedGroupId &&
        !_isLoadingGroupData) {
      // Load data only if we're in edit mode and haven't loaded this group yet
      _loadGroupData(selectedGroupId!);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isEdit ? 'Edit Group' : 'Add New Group',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
        const SizedBox(height: 20),
        TextField(
          controller: nameController,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

          decoration: const InputDecoration(
            labelText: 'Group Name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: descriptionController,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

          decoration: const InputDecoration(
            labelText: 'Description',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        const SizedBox(height: 15),
        TextField(
          controller: typeController,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),

          decoration: const InputDecoration(
            labelText: 'Group Type',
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

            return DropdownButtonFormField<String>(
              initialValue:
                  parentController.text.isEmpty ? '' : parentController.text,
              decoration: const InputDecoration(
                labelText: 'Parent Group (optional)',
                border: OutlineInputBorder(),
              ),
              items: groupNames.map((name) {
                return DropdownMenuItem<String>(
                  value: name,
                  child: Text(name.isEmpty ? 'None (Root Level)' : name,                                      style: TextStyle(fontSize: 16,color: Theme.of(context).textTheme.bodySmall?.color),
),
                );
              }).toList(),
              onChanged: (value) {
                parentController.text = value ?? '';
              },
            );
          },
        ),
      ],
    );
  }

  void clearFormFields() {
    nameController.clear();
    descriptionController.clear();
    typeController.clear();
    parentController.clear();
    subGroups.clear();
    selectedGroupId = null;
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
            Text('Select a group to view details',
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
    // Mobile: Show full screen detail view when editing/adding
    if (isMobile && rightPaneMode != RightPaneMode.empty) {
      return Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),color: Theme.of(context).iconTheme.color,
                onPressed: () {
                  setState(() {
                    rightPaneMode = RightPaneMode.empty;
                    selectedGroupId = null;
                  });
                },
              ),
              title: const Text('Group Details'),
              backgroundColor: Theme.of(context).appBarTheme.backgroundColor,

            ),
            body: SingleChildScrollView(
              child: _buildRightPaneContent(),
            ),
          ),
          Positioned(
            right: 10,
            top: 35,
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
                          color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.35),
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
                                onTap: () => _saveGroup(
                                    nameController.text,
                                    descriptionController.text,
                                    typeController.text,
                                    parentController.text,
                                    isEdit: isEdit),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Row(
                                    children: [
                                      Icon(Icons.save,
                                          size: 20,
                                          color: Theme.of(context).iconTheme.color),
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
                                          color: Theme.of(context).iconTheme.color),
                                    ],
                                  ),
                                ),
                              ),
                            if (!isEdit && !isAdd)
                              GestureDetector(
                                onTap: () => _deleteGroup(selectedGroupId!),
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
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
              // Left Pane - Groups List
              Expanded(
                flex: 2,
                child: Container(
                  color:Theme.of(context).scaffoldBackgroundColor,
                  child: Column(
                    children: [
                      // Header with Add Button

                      Container(

                        margin: MediaQuery.of(context).size.width < 800
                            ? const EdgeInsets.only(top: 30)
                            : const EdgeInsets.all(0),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).appBarTheme.backgroundColor,
                          border: Border(
                              bottom:
                                  BorderSide(color: Colors.grey, width: 0.5)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (MediaQuery.of(context).size.width < 800)
                              IconButton(
                                icon: const Icon(Icons.arrow_back),color: Theme.of(context).iconTheme.color,
                                onPressed: () {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (context) => const Home()));
                                },
                              ),
                            _showGroupSearch
                                ? Expanded(
                                    child: TextField(
                                      controller: searchController,
                                      focusNode: _searchFocusNode,
                                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface,fontSize: 17),
                                      onChanged: (value) {
                                        setState(() {
                                          searchQuery = value.toLowerCase();
                                        });
                                      },
                                      decoration: InputDecoration(
                                        hintText: 'Search groups',
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      ),
                                    ),
                                  )
                                : Text('Multiple Groups',
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                                                  icon: _showGroupSearch ? const Icon(Icons.close) : const Icon(Icons.search),

                                  onPressed: () {
                                    final willShow = !_showGroupSearch;
                                    setState(() => _showGroupSearch = willShow);
                                    if (!willShow) {
                                      searchController.clear();
                                      searchQuery = '';
                                    }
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
                                    //         final isMobile =
                                    //             MediaQuery.of(context).size.width <=
                                    //                 800;
                                    //         if (isMobile) {
                                    //           Navigator.push(
                                    //             context,
                                    //             MaterialPageRoute(
                                    //               builder: (context) =>
                                    //                   _RightPaneScreen(
                                    //                 selectedGroupName:
                                    //                     selectedGroupName!,
                                    //                 parentState: this,
                                    //               ),
                                    //             ),
                                    //           );
                                    //         } else {
                                    clearFormFields();
                                    setState(() {
                                      rightPaneMode = RightPaneMode.add;
                                      selectedGroupId = null;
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
                     const SizedBox(height: 20),

                      // Groups List with Hierarchy
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: _accountCollection('groups')
                              .where('category', isEqualTo: 'multiple')
                              .orderBy('name', descending: false)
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
                              return name.contains(searchQuery);
                            }).toList();

                            return ListView.builder(
                              padding: EdgeInsets.only(top: 0, bottom: 20),
                              itemCount: filteredDocs.length,
                              itemBuilder: (context, index) {
                                final doc = filteredDocs[index];
                                final data = doc.data() as Map<String, dynamic>;
                                final isSelected = selectedGroupId == doc.id;
                                final hasParent = data['parentGroup'] != null &&
                                  data['parentGroup'].isNotEmpty;
                                final subGroupsCount =
                                    data['subGroups']?.length ?? 0;

                                return Container(
                                  margin: isMobile
                                      ? const EdgeInsets.only(
                                          bottom: 10, left: 16, right: 16)
                                      : const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ?Theme.of(context).secondaryHeaderColor
                                        : Theme.of(context).scaffoldBackgroundColor,
                                    borderRadius: isMobile
                                        ? BorderRadius.circular(25)
                                        : BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Theme.of(context).secondaryHeaderColor,
                                      width: isSelected ? 1 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 1,
                                        child: Material(
                                          elevation: 2,
                                          color:Theme.of(context).scaffoldBackgroundColor,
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
                                                color: Theme.of(context).cardColor,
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
                                                  ?Theme.of(context).scaffoldBackgroundColor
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
                                                  data['name'] ??
                                                      'Unnamed Group',
                                                  style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.normal,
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
                                          subtitle: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                data['type'] ?? 'No',
                                                style: TextStyle(
                                                  color: const Color.fromARGB(
                                                      255, 87, 87, 87),
                                                  fontSize: 12,
                                                ),
                                              ),
                                              if (hasParent)
                                                const SizedBox(width: 10),
                                              if (hasParent)
                                                Text('|',
                                                    style: TextStyle(
                                                      color: Colors.grey,
                                                      fontSize: 13,
                                                    )),
                                              if (hasParent)
                                                const SizedBox(width: 10),
                                              if (hasParent)
                                                Text(
                                                  'Parent: ${data['parentGroup']}',
                                                  style: TextStyle(
                                                    color: Colors.orange,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          onTap: () {
                                            setState(() {
                                              selectedGroupId = doc.id;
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

              if (MediaQuery.of(context).size.width > 800)
                // Right Pane - Details/Form (Desktop only)
                Expanded(
                  flex: 3,
                  child: _buildRightPaneContent(),
                ),
            ],
          ),
        ),
        if (selectedGroupId != null || rightPaneMode == RightPaneMode.add)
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
                                onTap: () => _saveGroup(
                                    nameController.text,
                                    descriptionController.text,
                                    typeController.text,
                                    parentController.text,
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
                                onTap: () => _deleteGroup(selectedGroupId!),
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

  Future<void> _saveGroup(
      String name, String description, String type, String parentGroup,
      {required bool isEdit}) async {
    if (name.trim().isEmpty) {
      CustomSnackBar.show(
        context,
        message: 'Group name is required!',
        type: SnackBarType.warning,
      );
      return;
    }

    try {
      final groupData = {
        'name': name.trim(),
        'description': description.trim(),
        'type': type.trim(),
        'parentGroup': parentGroup.trim(),
        'category': 'multiple',
        'subGroups': [], // Will be populated when child groups are added
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isEdit && selectedGroupId != null) {
        final previousData = _loadedGroupData ?? <String, dynamic>{};
        final changedGroupField = _changedGroupField(previousData, groupData);
        await _accountCollection('groups')
            .doc(selectedGroupId)
            .update(groupData);
        await AppNotificationService.instance.record(
          kind: AppNotificationKind.updated,
          title: 'Group updated',
          body: 'Group ${groupData['name']} was updated successfully.',
          source: 'Group Management',
          payload: {
            'module': 'group',
            'entityType': 'Group',
            'entityName': groupData['name']?.toString(),
            'identifier': groupData['name']?.toString(),
            'entityId': selectedGroupId,
            'changedField': changedGroupField.key,
            'newValue': changedGroupField.value,
          },
        );
        CustomSnackBar.show(
          context,
          message: 'Group Added Succesfully',
          type: SnackBarType.success,
        );
        return;
      } else {
        final docRef = await _accountCollection('groups').add(groupData);

        // If has parent, update parent's subGroups array
        if (parentGroup.isNotEmpty) {
          final parentQuery = await _accountCollection('groups')
              .where('name', isEqualTo: parentGroup)
              .where('category', isEqualTo: 'multiple')
              .get();

          if (parentQuery.docs.isNotEmpty) {
            final parentDoc = parentQuery.docs.first;
            final currentSubGroups =
                List<String>.from(parentDoc.data()['subGroups'] ?? []);
            currentSubGroups.add(docRef.id);

            await _accountCollection('groups')
                .doc(parentDoc.id)
                .update({'subGroups': currentSubGroups});
          }
        }

        await AppNotificationService.instance.record(
          kind: AppNotificationKind.created,
          title: 'Group created',
          body: 'Group ${groupData['name']} was created successfully.',
          source: 'Group Management',
          payload: {
            'module': 'group',
            'entityType': 'Group',
            'entityName': groupData['name']?.toString(),
            'identifier': groupData['name']?.toString(),
            'entityId': docRef.id,
            'primaryDetail': 'Parent group: ${groupData['parentGroup']?.toString().isNotEmpty == true ? groupData['parentGroup'] : 'None'}',
            'secondaryDetail': 'Type: ${groupData['type']?.toString().isNotEmpty == true ? groupData['type'] : 'Unknown'}',
          },
        );

        CustomSnackBar.show(
          context,
          message: isEdit
              ? 'Group Updated successfully!'
              : 'Group Added successfully!',
          type: SnackBarType.success,
        );
      }

      setState(() {
        rightPaneMode = RightPaneMode.empty;
        selectedGroupId = null;
        _loadedGroupData = null;
      });
    } catch (e) {
      CustomSnackBar.show(
        context,
        message: 'Error Saving Group: $e',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _deleteGroup(String groupId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Group'),
        content: const Text(
            'Are you sure you want to delete this group? This will also remove it from parent groups.'),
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
        // Remove from parent's subGroups array first
        final groupDoc = await _accountCollection('groups')
            .doc(groupId)
            .get();
        if (groupDoc.exists) {
          final data = groupDoc.data()!;
          final parentGroup = data['parentGroup'];

          if (parentGroup != null && parentGroup.isNotEmpty) {
            final parentQuery = await _accountCollection('groups')
                .where('name', isEqualTo: parentGroup)
                .where('category', isEqualTo: 'multiple')
                .get();

            if (parentQuery.docs.isNotEmpty) {
              final parentDoc = parentQuery.docs.first;
              final currentSubGroups =
                  List<String>.from(parentDoc.data()['subGroups'] ?? []);
              currentSubGroups.remove(groupId);

              await _accountCollection('groups')
                  .doc(parentDoc.id)
                  .update({'subGroups': currentSubGroups});
            }
          }
        }

        await _accountCollection('groups')
            .doc(groupId)
            .delete();
        await AppNotificationService.instance.record(
          kind: AppNotificationKind.deleted,
          title: 'Group deleted',
          body: 'Group $groupId was deleted successfully.',
          source: 'Group Management',
          payload: {
            'module': 'group',
            'entityType': 'Group',
            'entityName': groupId,
            'identifier': groupId,
          },
        );
        setState(() {
          rightPaneMode = RightPaneMode.empty;
          selectedGroupId = null;
        });
        CustomSnackBar.show(
          context,
          message: 'Group Deleted Successfully',
          type: SnackBarType.success,
        );
      } catch (e) {
        CustomSnackBar.show(
          context,
          message: 'Error Deleting Group',
          type: SnackBarType.error,
        );
      }
    }
  }
}
