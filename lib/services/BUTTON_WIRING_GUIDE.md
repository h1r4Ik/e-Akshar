# Wiring DebitCreditNotePdfService to Generate Button

## Complete Button Implementation

### Step 1: Add Import at Top

```dart
import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';
```

### Step 2: Add Loading State to Your State Class

```dart
class _AddDebitNoteState extends State<AddDebitNote> {
  bool _isGenerating = false;  // Add this
  // ... rest of your state variables ...
}
```

### Step 3: Add the Handler Method

```dart
Future<void> _handleGenerateNote() async {
  // Validate form
  final formState = _formKey.currentState;
  if (formState == null || !formState.validate()) {
    CustomSnackBar.show(
      context,
      message: 'Please fill all required fields',
      type: SnackBarType.error,    import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';
    );
    return;
  }

  // Validate products
  final nonEmptyProducts = products
      .where((p) => p.descriptionController.text.trim().isNotEmpty)
      .toList();

  if (nonEmptyProducts.isEmpty) {
    CustomSnackBar.show(
      context,
      message: 'Please add at least one product',
      type: SnackBarType.error,
    );
    return;
  }

  // Check for duplicate note number
  final isDuplicate = await _isDuplicateNoteNumber(_noteNoController.text);
  if (isDuplicate) {
    CustomSnackBar.show(
      context,
      message: 'Debit note number already exists',
      type: SnackBarType.error,
    );
    return;
  }

  // Prepare products
  final productList = nonEmptyProducts.map((p) => p.toMap()).toList();

  // Show loading state
  setState(() => _isGenerating = true);

  try {
    // Call the service
    await DebitCreditNotePdfService.generateAndSaveNote(
      noteType: NoteType.debitNote,
      noteNo: _noteNoController.text,
      date: _dateController.text,
      billRef: _billRefController.text,
      reason: _reasonController.text,
      clientName: _clientNameController.text,
      clientGstin: _clientGstinController.text,
      clientAddress: _clientAddressController.text,
      clientCPS: _clientCPSController.text,
      products: productList,
      discount: _discountAllController.text,
      discountAmount: _discountedAmountController.text,
      total: _totalController.text,
      taxableAmount: _taxableAmountController.text,
      sgst: _sgstController.text,
      sgstAmount: _sgstAmountController.text,
      cgst: _cgstController.text,
      cgstAmount: _cgstAmountController.text,
      igst: _igstController.text,
      igstAmount: _igstAmountController.text,
      roundOff: _roundoffController.text,
      grandTotal: _grandTotalController.text,
      context: context,
      existingNoteId: widget.noteId,  // null for create, ID for edit
    );

    // Clear form on successful create (not on edit)
    if (!isEditMode) {
      _clearForm();
    }

    setState(() => _isGenerating = false);
  } catch (e) {
    setState(() => _isGenerating = false);
    debugPrint('Error: $e');
    // Snackbar is already shown by service
  }
}
```

### Step 4: Add Button to UI

In your `build()` method's `bottomNavigationBar`:

```dart
@override
Widget build(BuildContext context) {
  return Scaffold(
    body: Form(
      key: _formKey,
      child: ListView(
        // ... your form fields ...
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: _isGenerating ? null : _handleGenerateNote,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            backgroundColor: const Color(0xFF2E7D32),
            disabledBackgroundColor: Colors.grey,
          ),
          child: _isGenerating
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  isEditMode ? 'Update Note' : 'Generate Note',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    ),
  );
}
```

## For Credit Note (add_credit_note.dart)

Same implementation, but change:
```dart
noteType: NoteType.creditNote,  // Instead of debitNote
```

## Full Example Integration

```dart
import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';

class _AddDebitNoteState extends State<AddDebitNote> {
  final _formKey = GlobalKey<FormState>();
  bool _isGenerating = false;  // ✅ Add this
  
  // ... all your TextEditingControllers ...

  Future<void> _handleGenerateNote() async {
    // ✅ Add the handler method here
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Form(
        key: _formKey,
        child: ListView(
          children: [
            // ... form fields ...
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton(
            onPressed: _isGenerating ? null : _handleGenerateNote,  // ✅ Wire here
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _isGenerating
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Generate & Save Note'),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    // ... dispose all controllers ...
    super.dispose();
  }
}
```

## Alternative: With Progress Indicator

If you want a more detailed progress UI:

```dart
Future<void> _handleGenerateNote() async {
  // ... validation ...

  setState(() => _isGenerating = true);

  try {
    // Show a dialog while generating
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          content: Row(
            children: const [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Generating PDF...'),
            ],
          ),
        ),
      );
    }

    // Call service
    await DebitCreditNotePdfService.generateAndSaveNote(
      // ... parameters ...
    );

    // Close dialog
    if (mounted) Navigator.pop(context);

    if (!isEditMode) _clearForm();
    setState(() => _isGenerating = false);
  } catch (e) {
    // Close dialog if open
    if (mounted) {
      Navigator.pop(context);
      setState(() => _isGenerating = false);
    }
  }
}
```

## Button States

```dart
ElevatedButton(
  onPressed: _isGenerating 
      ? null  // Disabled while generating
      : _handleGenerateNote,  // Enabled otherwise
  child: _isGenerating
      ? const CircularProgressIndicator()
      : const Text('Generate Note'),
)
```

## Quick Checklist

- [ ] Import service at top: `import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';`
- [ ] Add `bool _isGenerating = false;` to state
- [ ] Create `_handleGenerateNote()` method
- [ ] Wire button's `onPressed: _handleGenerateNote`
- [ ] Use loading indicator while generating: `child: _isGenerating ? CircularProgressIndicator() : Text(...)`
- [ ] Set button disabled while loading: `onPressed: _isGenerating ? null : _handleGenerateNote`
- [ ] For credit note, change `NoteType.debitNote` to `NoteType.creditNote`

## Expected Behavior

1. User clicks button
2. Button becomes disabled & shows loading spinner
3. Form validation runs
4. PDF generated
5. Saved to Firestore & Firebase Storage
6. Button re-enables
7. Success snackbar shown (by service)
8. Form clears (for new notes only)

---

**That's it!** Your button is now fully wired to the service. 🎉
