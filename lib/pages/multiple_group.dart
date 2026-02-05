import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:iconsax/iconsax.dart';
import 'package:e_akshar/widget/snakebar.dart';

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
          padding: const EdgeInsets.all(40),
          child: _buildGroupForm(isEdit: false),
        );
      case RightPaneMode.edit:
        if (selectedGroupId == null) return _emptyState();
        return Container(
          color: const Color(0xFFF8FAFF),
          padding: const EdgeInsets.all(40),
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
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return _emptyState();
            }

            final group = snapshot.data!.data() as Map<String, dynamic>;
            return Container(
              color: const Color(0xFFF8FAFF),
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Group Details',
                      style: AppWidget.headerTextFieldStyle()),
                  const SizedBox(height: 20),
                  _buildDetailRow('Name', group['name'] ?? 'N/A'),
                  _buildDetailRow('Description', group['description'] ?? 'N/A'),
                  _buildDetailRow('Type', group['type'] ?? 'N/A'),
                  _buildDetailRow('Parent Group', group['parentGroup'] ?? ''),
                  _buildDetailRow('Sub Groups',
                      group['subGroups']?.length.toString() ?? '0'),
                  if ((group['subGroups']?.length ?? 0) > 0)
                    SizedBox(
                      height: 20,
                    ),
                  if ((group['subGroups']?.length ?? 0) > 0)
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('groups')
                            .where('category', isEqualTo: 'multiple')
                            .where('parentGroup', isEqualTo: group['name'] ?? '')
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
                                    horizontal: 90, vertical: 4),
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
                                      flex: 6,
                                      child: ListTile(
                                        title: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                data['name'] ?? 'Unnamed Group',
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
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 5,
                                                      vertical: 5),
                                                  decoration: BoxDecoration(
                                                    color: const Color.fromARGB(
                                                        255, 216, 216, 216),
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
                        label: const Text('Edit Group'),
                        style: ElevatedButton.styleFrom(
                          
                          foregroundColor: const Color.fromARGB(255, 40, 40, 40),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: () => _deleteGroup(selectedGroupId!),
                        icon: const Icon(Iconsax.trash),
                        label: const Text('Delete'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(175, 244, 67, 54),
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
            child: Text('$label:', style: AppWidget.settingTextFieldStyle().copyWith(color: Colors.black)),
          ),
          Expanded(
            child: Text(value, style: AppWidget.lightTextFieldStyle()),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupForm({required bool isEdit}) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final typeController = TextEditingController();
    final parentController = TextEditingController();

    if (isEdit && selectedGroupId != null) {
      // Load existing data for edit
      FirebaseFirestore.instance
          .collection('groups')
          .doc(selectedGroupId)
          .get()
          .then((doc) {
        if (doc.exists) {
          final data = doc.data()!;
          nameController.text = data['name'] ?? '';
          descriptionController.text = data['description'] ?? '';
          typeController.text = data['type'] ?? '';
          parentController.text = data['parentGroup'] ?? '';
        }
      });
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
              initialValue: parentController.text.isEmpty ? '' : parentController.text,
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
        const SizedBox(height: 30),
        Row(
          children: [
            ElevatedButton(
              onPressed: () => _saveGroup(
                nameController.text,
                descriptionController.text,
                typeController.text,
                parentController.text,
                isEdit: isEdit,
              ),
              style: ElevatedButton.styleFrom(
                
                foregroundColor: const Color.fromARGB(255, 44, 44, 44),
              ),
              child: Text(isEdit ? 'Update Group' : 'Save Group'),
            ),
            const SizedBox(width: 10),
            TextButton(
              onPressed: () {
                setState(() {
                  rightPaneMode = RightPaneMode.empty;
                  selectedGroupId = null;
                });
              },
              child: const Text('Cancel'),
            ),
          ],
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
    return Scaffold(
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
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: Colors.grey, width: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Multiple Groups',
                            style: AppWidget.boldTextFieldStyle()),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              rightPaneMode = RightPaneMode.add;
                              selectedGroupId = null;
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

                  // Groups List with Hierarchy
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('groups')
                          .where('category', isEqualTo: 'multiple')
                         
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
                                    flex: 6,
                                    child: ListTile(
                                      title: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              data['name'] ?? 'Unnamed Group',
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

          // Right Pane - Details/Form
          Expanded(
            flex: 3,
            child: _buildRightPaneContent(),
          ),
        ],
      ),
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
          message: isEdit?'Group Updated successfully!': 'Group Added successfully!',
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
