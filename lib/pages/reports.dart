import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:e_akshar/widget/widget_support.dart';
import 'package:open_file/open_file.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:jumping_dot/jumping_dot.dart';

class Reports extends StatefulWidget {
  const Reports({super.key});

  @override
  State<Reports> createState() => _ReportsState();
}

class _ReportsState extends State<Reports> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  bool _isSelectionMode = false;
  final Set<String> _selectedDocIds = {};

  Future<void> _pickAndUploadFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xls', 'xlsx'],
    );

    if (result != null) {
      PlatformFile file = result.files.first;
      File fileToUpload = File(file.path!);

      try {
        String fileName =
            '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
        Reference ref = _storage.ref().child('reports/$fileName');
        UploadTask uploadTask = ref.putFile(fileToUpload);

        await uploadTask.whenComplete(() async {
          String downloadURL = await ref.getDownloadURL();
          await _firestore.collection('reports').add({
            'fileName': file.name,
            'downloadURL': downloadURL,
            'uploadedAt': FieldValue.serverTimestamp(),
          });
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(
            const SnackBar(content: Text('File uploaded successfully!')));
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to upload file: $e')));
      }
    }
  }

  Future<void> _openFile(String url, String fileName) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/$fileName';
      final dio = Dio();

      await dio.download(url, filePath);

      OpenFile.open(filePath);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open file: $e')));
    }
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedDocIds.clear();
      }
    });
  }

  void _toggleSelection(String docId) {
    setState(() {
      if (_selectedDocIds.contains(docId)) {
        _selectedDocIds.remove(docId);
      } else {
        _selectedDocIds.add(docId);
      }
    });
  }

  Future<void> _deleteSelectedReports() async {
    if (_selectedDocIds.isEmpty) return;

    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Reports'),
            content: Text(
                'Are you sure you want to delete ${_selectedDocIds.length} selected report(s)?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      for (String docId in _selectedDocIds) {
        DocumentSnapshot doc =
            await _firestore.collection('reports').doc(docId).get();
        String downloadURL = doc['downloadURL'];
        Reference ref = _storage.refFromURL(downloadURL);
        await ref.delete();
        await _firestore.collection('reports').doc(docId).delete();
      }
      setState(() {
        _selectedDocIds.clear();
        _isSelectionMode = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selected reports deleted successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete reports: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Year-Vise Reports", style: AppWidget.boldTextFieldStyle()),
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteSelectedReports,
            ),
          IconButton(
            icon: Icon(_isSelectionMode ? Icons.close : Icons.select_all),
            onPressed: _toggleSelectionMode,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Container(
          color: const Color(0xFFf9fdff),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 20.0,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8DC6FB), Colors.white],
                    begin: Alignment.bottomRight,
                    end: Alignment.topLeft,
                  ),
                  border:
                      Border.all(color: const Color(0xFF8DC6FB), width: 2.0),
                  borderRadius: BorderRadius.circular(30.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withAlpha(51),
                      spreadRadius: 3.0,
                      blurRadius: 8.0,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // First Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // 3. The icon and text, now without their own Material background
                        Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 0.0,
                                vertical: 0.0,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10.0,
                                vertical: 6.0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0xFF1A2D90),
                                  width: 1.0,
                                ),
                                borderRadius: BorderRadius.circular(25.0),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withAlpha(51),
                                    spreadRadius: 3.0,
                                    blurRadius: 8.0,
                                  ),
                                ],
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    FontAwesomeIcons.lightbulb,
                                    color: Color(0xFF1A2D90),
                                    size: 20.0,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Add your year vise report in supported xls. or .xlsx format only",
                                style: AppWidget.subTextFieldStyle(),
                                softWrap: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 450,
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('reports')
                      .orderBy('uploadedAt', descending: true)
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
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Image(
                          image: AssetImage("assets/port_empty.png"),
                          height: 250.0,
                          width: 250.0,
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        var doc = snapshot.data!.docs[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          child: _isSelectionMode
                              ? CheckboxListTile(
                                  value: _selectedDocIds.contains(doc.id),
                                  onChanged: (bool? value) =>
                                      _toggleSelection(doc.id),
                                  title: Text(
                                    doc['fileName'],
                                    style: AppWidget.subTextFieldStyle(),
                                  ),
                                  secondary: const Icon(
                                    Icons.description,
                                    color: Color(0xFF1A2D90),
                                  ),
                                )
                              : ListTile(
                                  leading: const Icon(
                                    Icons.description,
                                    color: Color(0xFF1A2D90),
                                  ),
                                  title: Text(
                                    doc['fileName'],
                                    style: AppWidget.subTextFieldStyle(),
                                  ),
                                  onTap: () => _openFile(
                                      doc['downloadURL'], doc['fileName']),
                                ),
                        );
                      },
                    );
                  },
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 50.0,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        GestureDetector(
                          onTap: _pickAndUploadFile,
                          child: const Column(
                            children: [
                              Icon(
                                Icons.add_circle_rounded,
                                color: Color(0xFF1A2D90),
                                size: 60.0,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
