import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// A searchable dialog that lets the user select one or more bills from
/// the active account's `bills` collection.
class MultiBillPickerDialog extends StatefulWidget {
  final CollectionReference<Map<String, dynamic>> billsCollection;
  final List<String> initiallySelectedBillNos;

  const MultiBillPickerDialog({
    super.key,
    required this.billsCollection,
    this.initiallySelectedBillNos = const [],
  });

  @override
  State<MultiBillPickerDialog> createState() => _MultiBillPickerDialogState();
}

class _MultiBillPickerDialogState extends State<MultiBillPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _allBills = [];
  late Set<String> _selectedBillNos;

  @override
  void initState() {
    super.initState();
    _selectedBillNos = widget.initiallySelectedBillNos
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    _fetchBills();
  }

  Future<void> _fetchBills() async {
    try {
      final snapshot = await widget.billsCollection.get();
      final bills = snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['_docId'] = doc.id;
        return data;
      }).toList();

      bills.sort((a, b) {
        final aNum = int.tryParse((a['billNo'] ?? '').toString());
        final bNum = int.tryParse((b['billNo'] ?? '').toString());
        if (aNum != null && bNum != null) {
          return bNum.compareTo(aNum);
        }
        return (b['billNo'] ?? '').toString().compareTo((a['billNo'] ?? '').toString());
      });

      if (mounted) {
        setState(() {
          _allBills = bills;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _allBills.where((bill) {
      if (query.isEmpty) return true;
      final billNo = (bill['billNo'] ?? '').toString().toLowerCase();
      final client = (bill['clientName'] ?? '').toString().toLowerCase();
      final party = (bill['party'] ?? '').toString().toLowerCase();
      final date = (bill['date'] ?? '').toString().toLowerCase();
      return billNo.contains(query) ||
          client.contains(query) ||
          party.contains(query) ||
          date.contains(query);
    }).toList();

    return AlertDialog(
      title: const Text('Select Reference Bills'),
      content: SizedBox(
        width: 480,
        height: 440,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by bill no, party, or date...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text('Error loading bills: $_error'))
                      : filtered.isEmpty
                          ? const Center(child: Text('No matching bills found'))
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final bill = filtered[index];
                                final billNo = (bill['billNo'] ?? '').toString().trim();
                                final clientName = (bill['clientName'] ?? '').toString();
                                final party = (bill['party'] ?? '').toString();
                                final date = (bill['date'] ?? '').toString();
                                final total = (bill['grandTotal'] ?? bill['total'] ?? '0').toString();
                                final isChecked = _selectedBillNos.contains(billNo);

                                return CheckboxListTile(
                                  value: isChecked,
                                  dense: true,
                                  controlAffinity: ListTileControlAffinity.leading,
                                  title: Text(
                                    'Bill #$billNo${clientName.isNotEmpty ? ' • $clientName' : ''}',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Text(
                                    [
                                      if (party.isNotEmpty) party,
                                      if (date.isNotEmpty) date,
                                      '₹$total',
                                    ].join('  |  '),
                                  ),
                                  onChanged: billNo.isEmpty
                                      ? null
                                      : (checked) {
                                          setState(() {
                                            if (checked == true) {
                                              _selectedBillNos.add(billNo);
                                            } else {
                                              _selectedBillNos.remove(billNo);
                                            }
                                          });
                                        },
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final selectedBills = _allBills
                .where((b) => _selectedBillNos.contains((b['billNo'] ?? '').toString().trim()))
                .toList();
            Navigator.of(context).pop(selectedBills);
          },
          child: Text('Apply (${_selectedBillNos.length})'),
        ),
      ],
    );
  }
}
