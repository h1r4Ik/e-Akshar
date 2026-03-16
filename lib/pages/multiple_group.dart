import 'package:e_akshar/pages/home.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snackbar.dart';
import 'package:jumping_dot/jumping_dot.dart';
import 'dart:ui';

class MultipleGroup extends StatefulWidget {
  const MultipleGroup({super.key});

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
  TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool _showGroupSearch = false;

  // Form controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController typeController = TextEditingController();
  final TextEditingController parentController = TextEditingController();
  List<String> subGroups = [];

  @override
  void initState() {
    super.initState();
  }

  void _loadGroupData(String groupId) async {
    if (_loadedGroupId == groupId) return; // Already loaded
    if (_isLoadingGroupData) return; // Prevent concurrent loads

    _isLoadingGroupData = true;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('groups')
          .doc(groupId)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data()!;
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
    searchController.dispose();
    nameController.dispose();
    descriptionController.dispose();
    typeController.dispose();
    parentController.dispose();
    super.dispose();
  }

  Widget _buildRightPaneContent() {
    switch (rightPaneMode) {
      case RightPaneMode.empty:
        return _emptyState();
      case RightPaneMode.add:
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: const EdgeInsets.all(40),
          child: _buildGroupForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedGroupId == null) return _emptyState();
        final isMobile = MediaQuery.of(context).size.width <= 800;
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: isMobile
              ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
              : const EdgeInsets.all(40),
          child: _buildGroupForm(isEdit: true),
        );
      case RightPaneMode.details:
        if (selectedGroupId == null) return _emptyState();
        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('groups')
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
                color: const Color(0xFFF8FAFF),
                padding: const EdgeInsets.all(30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    !isMobile
                        ? Text('Group Details',
                            style: AppWidget.headerTextFieldStyle())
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
                          stream: FirebaseFirestore.instance
                              .collection('groups')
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
                                      ? const EdgeInsets.symmetric(
                                          horizontal: 20, vertical: 6)
                                      : const EdgeInsets.symmetric(
                                          horizontal: 100, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color.fromARGB(
                                            130, 227, 242, 253)
                                        : Colors.white,
                                    borderRadius: isMobile? BorderRadius.circular(25):BorderRadius.circular(8),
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
                                           borderRadius: isMobile? BorderRadius.circular(25): BorderRadius.only(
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
                                                borderRadius: isMobile? BorderRadius.circular(25): BorderRadius.only(
                                                    topRight:
                                                        Radius.circular(20),
                                                    bottomRight:
                                                        Radius.circular(20),
                                                    topLeft: Radius.circular(8),
                                                    bottomLeft:
                                                        Radius.circular(8))),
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

  Widget _buildGroupForm({required bool isEdit}) {
    // Clear form fields when adding new group
    if (!isEdit) {
      if (nameController.text.isNotEmpty) {
        nameController.clear();
        descriptionController.clear();
        typeController.clear();
        parentController.clear();
        subGroups.clear();
        _loadedGroupId = null;
      }
    } else if (isEdit &&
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
            style: AppWidget.headerTextFieldStyle()),
        const SizedBox(height: 20),
        TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Group Name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: descriptionController,
          decoration: const InputDecoration(
            labelText: 'Description',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        const SizedBox(height: 15),
        TextField(
          controller: typeController,
          decoration: const InputDecoration(
            labelText: 'Group Type',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 15),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('groups').snapshots(),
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
                  child: Text(name.isEmpty ? 'None (Root Level)' : name),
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
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    rightPaneMode = RightPaneMode.empty;
                    selectedGroupId = null;
                  });
                },
              ),
              title: const Text('Group Details'),
              backgroundColor: const Color.fromARGB(255, 255, 255, 255),
            ),
            body: SingleChildScrollView(
              child: _buildRightPaneContent(),
            ),
          ),
          Positioned(
            right: 10,
            top: 10,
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
                                onTap: () => _deleteGroup(selectedGroupId!),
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
              // Left Pane - Groups List
              Expanded(
                flex: 2,
                child: Container(
                  color: Colors.white,
                  child: Column(
                    children: [
                      // Header with Add Button

                      Container(
                        margin: MediaQuery.of(context).size.width < 800
                            ? const EdgeInsets.only(top: 30)
                            : const EdgeInsets.all(0),
                        padding: const EdgeInsets.all(10),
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
                            Text('Multiple Groups',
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
                                    nameController.clear();
                                    descriptionController.clear();
                                    typeController.clear();
                                    parentController.clear();
                                    setState(() {
                                      rightPaneMode = RightPaneMode.add;
                                      selectedGroupId = null;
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
                      if (_showGroupSearch)
                        // Search Bar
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
                              hintText: 'Search groups...',
                              prefixIcon: const Icon(Icons.search),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      if (!_showGroupSearch) const SizedBox(height: 20),

                      // Groups List with Hierarchy
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('groups')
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
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color.fromARGB(
                                            130, 227, 242, 253)
                                        : Colors.white,
                                    borderRadius: isMobile? BorderRadius.circular(25): BorderRadius.circular(8),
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
                                          borderRadius: isMobile? BorderRadius.circular(25): BorderRadius.only(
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
                                                borderRadius: isMobile? BorderRadius.circular(25): BorderRadius.only(
                                                    topRight:
                                                        Radius.circular(20),
                                                    bottomRight:
                                                        Radius.circular(20),
                                                    topLeft: Radius.circular(8),
                                                    bottomLeft:
                                                        Radius.circular(8))),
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
        await FirebaseFirestore.instance
            .collection('groups')
            .doc(selectedGroupId)
            .update(groupData);
        CustomSnackBar.show(
          context,
          message: 'Group Added Succesfully',
          type: SnackBarType.success,
        );
        return;
      } else {
        final docRef = await FirebaseFirestore.instance
            .collection('groups')
            .add(groupData);

        // If has parent, update parent's subGroups array
        if (parentGroup.isNotEmpty) {
          final parentQuery = await FirebaseFirestore.instance
              .collection('groups')
              .where('name', isEqualTo: parentGroup)
              .where('category', isEqualTo: 'multiple')
              .get();

          if (parentQuery.docs.isNotEmpty) {
            final parentDoc = parentQuery.docs.first;
            final currentSubGroups =
                List<String>.from(parentDoc.data()['subGroups'] ?? []);
            currentSubGroups.add(docRef.id);

            await FirebaseFirestore.instance
                .collection('groups')
                .doc(parentDoc.id)
                .update({'subGroups': currentSubGroups});
          }
        }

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
        final groupDoc = await FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId)
            .get();
        if (groupDoc.exists) {
          final data = groupDoc.data()!;
          final parentGroup = data['parentGroup'];

          if (parentGroup != null && parentGroup.isNotEmpty) {
            final parentQuery = await FirebaseFirestore.instance
                .collection('groups')
                .where('name', isEqualTo: parentGroup)
                .where('category', isEqualTo: 'multiple')
                .get();

            if (parentQuery.docs.isNotEmpty) {
              final parentDoc = parentQuery.docs.first;
              final currentSubGroups =
                  List<String>.from(parentDoc.data()['subGroups'] ?? []);
              currentSubGroups.remove(groupId);

              await FirebaseFirestore.instance
                  .collection('groups')
                  .doc(parentDoc.id)
                  .update({'subGroups': currentSubGroups});
            }
          }
        }

        await FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId)
            .delete();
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
