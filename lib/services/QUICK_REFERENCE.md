# DebitCreditNotePdfService - Quick Reference

## 🚀 Quick Start (30 seconds)

### 1. Import
```dart
import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';
```

### 2. Call Service
```dart
await DebitCreditNotePdfService.generateAndSaveNote(
  noteType: NoteType.debitNote,  // or creditNote
  noteNo: '001',
  date: '15/06/2026',
  billRef: 'INV-001',
  reason: 'Goods returned',
  clientName: 'ABC Traders',
  clientGstin: '24AAXXX0000X1Z0',
  clientAddress: 'Street Address',
  clientCPS: 'City-12345-State',
  products: [
    {
      'description': 'Item 1',
      'hsn': '61091',
      'qty': '10',
      'rate': '100',
      'discountInt': '5',
      'amount': '950',
    }
  ],
  discount: '5',           // %
  discountAmount: '500',   // calculated
  total: '10000',
  taxableAmount: '9500',
  sgst: '2.5',            // %
  sgstAmount: '237.50',   // calculated
  cgst: '2.5',            // %
  cgstAmount: '237.50',   // calculated
  igst: '0',              // %
  igstAmount: '0',        // calculated
  roundOff: '0.50',       // calculated
  grandTotal: '9975',     // final
  context: context,
  existingNoteId: null,   // null for create, docId for edit
);
```

## 📋 Key Enums & Types

```dart
enum NoteType {
  debitNote,
  creditNote
}

// Product Map Template
Map<String, String> productMap = {
  'description': 'String',
  'hsn': 'String',
  'qty': 'String (number)',
  'box': 'String (optional)',
  'rate': 'String (number)',
  'discountInt': 'String (% as number)',
  'amount': 'String (number)',
};
```

## 🔄 Firestore Collections

| Note Type | Collection | Path Format |
|-----------|-----------|-------------|
| Debit | `Debit_notes` | `Debit_notes/{docId}` |
| Credit | `credit_notes` | `credit_notes/{docId}` |

## 💾 File Locations

### Mobile
```
Android: /storage/emulated/0/Download/DN_ClientName_001.pdf
iOS:     {AppDocs}/CN_ClientName_001.pdf
```

### Desktop
```
Windows/Mac/Linux: D:\OneDrive\Desktop\AksharDepo\Bills\ClientName\DN_ClientName_001.pdf
```

## 🔗 Firebase Storage Structure

```
gs://bucket/
  ├── debit_notes/
  │   └── 001/
  │       └── note_001.pdf
  └── credit_notes/
      └── 001/
          └── note_001.pdf
```

## ✅ Validation Checklist

Before calling the service, ensure:

- [ ] Note number is unique (or existingNoteId provided for edit)
- [ ] All required fields are non-empty strings
- [ ] Amount strings are valid numbers (e.g., "100.50")
- [ ] At least one product exists
- [ ] Product amounts are properly calculated
- [ ] Tax amounts sum correctly
- [ ] Context is valid and mounted
- [ ] Firestore rules allow write access

## 🎯 Common Use Cases

### Create New Debit Note
```dart
await DebitCreditNotePdfService.generateAndSaveNote(
  noteType: NoteType.debitNote,
  // ... parameters ...
  existingNoteId: null,  // Key: null for create
);
```

### Edit Existing Credit Note
```dart
await DebitCreditNotePdfService.generateAndSaveNote(
  noteType: NoteType.creditNote,
  // ... parameters ...
  existingNoteId: widget.noteId,  // Key: provide ID for edit
);
```

### Handle Errors
```dart
try {
  await DebitCreditNotePdfService.generateAndSaveNote(/*...*/);
} catch (e) {
  print('Error: $e');
  // Show error to user
}
```

## 🛠️ Helper Methods (Public)

### Generate PDF + Save All
```dart
static Future<void> generateAndSaveNote({
  required NoteType noteType,
  required String noteNo,
  required String date,
  required String billRef,
  required String reason,
  // ... 18 more required params ...
  String? existingNoteId,
})
```

No other public methods; everything else is internal.

## 📊 Response Behavior

| Scenario | Action |
|----------|--------|
| Success | ✅ Snackbar shown + Firestore doc created/updated + PDF saved locally |
| Firebase fail | ⚠️ PDF saved but no URL in Firestore (non-critical) |
| File save fail | ❌ Error thrown + Snackbar shown |
| Validation fail | ❌ Form validation error (in calling code) |

## 🔌 Integration Pattern

```dart
// In your state class
Future<void> handleSave() async {
  // 1. Validate form
  if (!_formKey.currentState!.validate()) return;
  
  // 2. Prepare data
  final products = _prepareProductList();
  
  // 3. Call service
  setState(() => isLoading = true);
  try {
    await DebitCreditNotePdfService.generateAndSaveNote(
      noteType: NoteType.debitNote,
      // ... all params ...
    );
    
    // 4. Success handling
    if (!isEditMode) _clearForm();
    setState(() => isLoading = false);
  } catch (e) {
    setState(() => isLoading = false);
    // Error already shown by service
  }
}
```

## ⚡ Performance Notes

- PDF generation: ~2-3s (varies by product count)
- Firebase upload: ~1-2s (depends on network)
- Total time: ~3-5s typically
- UI should show loading indicator

## 🐛 Common Issues

| Issue | Solution |
|-------|----------|
| "Collection not found" | Check Firestore rules + collection names |
| "File permission denied" | Android: Check WRITE_EXTERNAL_STORAGE |
| "PDF not saving" | Desktop: Verify folder exists and is writable |
| "NoteType undefined" | Import enum: `import '...debit_credit_note_pdf_service.dart'` |
| "Text overflow" | Reduce font or adjust table widths |

## 📚 Full Documentation

For detailed docs, see:
- `lib/services/DEBIT_CREDIT_NOTE_PDF_SERVICE.md` - Complete reference
- `lib/services/REFACTORING_GUIDE.md` - Step-by-step integration
- `lib/services/debit_credit_note_pdf_service.dart` - Source code

## 🎓 Example Complete Integration

```dart
import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';

class _AddDebitNoteState extends State<AddDebitNote> {
  final _formKey = GlobalKey<FormState>();
  // ... other state ...
  bool _isGenerating = false;

  Future<void> _saveNote() async {
    // Validate
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    // Prepare products
    final products = _products
        .where((p) => p.description.isNotEmpty)
        .map((p) => p.toMap())
        .toList();

    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one product')),
      );
      return;
    }

    setState(() => _isGenerating = true);

    try {
      // Single service call
      await DebitCreditNotePdfService.generateAndSaveNote(
        noteType: NoteType.debitNote,
        noteNo: _noteNo,
        date: _date,
        billRef: _billRef,
        reason: _reason,
        clientName: _clientName,
        clientGstin: _clientGstin,
        clientAddress: _clientAddress,
        clientCPS: _clientCPS,
        products: products,
        discount: _discount,
        discountAmount: _discountAmount,
        total: _total,
        taxableAmount: _taxableAmount,
        sgst: _sgst,
        sgstAmount: _sgstAmount,
        cgst: _cgst,
        cgstAmount: _cgstAmount,
        igst: _igst,
        igstAmount: _igstAmount,
        roundOff: _roundOff,
        grandTotal: _grandTotal,
        context: context,
        existingNoteId: widget.noteId,
      );

      // Clear form on success (create mode only)
      if (!isEditMode) {
        _clearForm();
      }

      setState(() => _isGenerating = false);
    } catch (e) {
      setState(() => _isGenerating = false);
      // Error already shown by service snackbar
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Form(
        key: _formKey,
        child: ListView(
          children: [
            // ... form fields ...
            ElevatedButton(
              onPressed: _isGenerating ? null : _saveNote,
              child: _isGenerating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save & Generate PDF'),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

**Created**: June 4, 2026  
**Service File**: `lib/services/debit_credit_note_pdf_service.dart`  
**Documentation**: `lib/services/DEBIT_CREDIT_NOTE_PDF_SERVICE.md`  
**Refactoring Guide**: `lib/services/REFACTORING_GUIDE.md`
