# Debit & Credit Note PDF Service Documentation

## Overview

The `DebitCreditNotePdfService` is a comprehensive PDF generation and storage service for debit and credit notes in the e-Akshar application. It handles:

- PDF generation with proper formatting and layout
- File saving (mobile and desktop)
- Firebase Storage upload
- Firestore database storage
- Multi-page support with pagination

## Features

### 1. **Note Type Support**
- Debit Notes (stored in `Debit_notes` collection)
- Credit Notes (stored in `credit_notes` collection)

### 2. **PDF Components**
- Company header with GSTIN and contact details
- Party/Client information block with GSTIN
- Note details (Note No., Date, Bill Reference)
- Product table with columns:
  - No., Description, HSN, Qty, Rate, Amount
  - Automatic quantity summation
- Tax calculations (SGST, CGST, IGST)
- Bank details and amount in words
- Terms & conditions section
- Signature area

### 3. **Data Persistence**
- Automatic pagination for products (25 items per page)
- Storage to appropriate Firestore collection
- PDF URL storage in Firestore
- File saving to Downloads/Custom folder

## Usage Example

### Basic Integration in add_debit_note.dart or add_credit_note.dart

```dart
import 'package:e_akshar/services/debit_credit_note_pdf_service.dart';

// Call this in your save/submit handler:
await DebitCreditNotePdfService.generateAndSaveNote(
  noteType: NoteType.debitNote, // or NoteType.creditNote
  noteNo: _noteNoController.text,
  date: _dateController.text,
  billRef: _billRefController.text,
  reason: _reasonController.text,
  clientName: _clientNameController.text,
  clientGstin: _clientGstinController.text,
  clientAddress: _clientAddressController.text,
  clientCPS: _clientCPSController.text,
  products: productList, // List<Map<String, String>>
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
  existingNoteId: widget.noteId, // null for create, id for edit
);
```

## Method Signature

```dart
static Future<void> generateAndSaveNote({
  required NoteType noteType,           // debitNote or creditNote
  required String noteNo,                // Note number (e.g., "001")
  required String date,                  // Date (e.g., "15/06/2026")
  required String billRef,               // Referenced bill number
  required String reason,                // Reason for note
  required String clientName,            // Client/Party name
  required String clientGstin,           // Client GSTIN
  required String clientAddress,         // Street address
  required String clientCPS,             // City-Pin-State
  required List<Map<String, String>> products,  // Product list
  required String discount,              // Discount percentage
  required String discountAmount,        // Calculated discount amount
  required String total,                 // Subtotal
  required String taxableAmount,         // Taxable amount
  required String sgst,                  // SGST percentage
  required String sgstAmount,            // Calculated SGST amount
  required String cgst,                  // CGST percentage
  required String cgstAmount,            // Calculated CGST amount
  required String igst,                  // IGST percentage
  required String igstAmount,            // Calculated IGST amount
  required String roundOff,              // Round-off amount
  required String grandTotal,            // Final total
  required BuildContext context,         // For snackbar display
  String? existingNoteId,               // For edit mode (null = create)
})
```

## Product Map Format

Each product in the `products` list should be a `Map<String, String>` with the following keys:

```dart
{
  'description': 'Product description',
  'hsn': 'HSN Code',
  'qty': '10',           // Quantity as string
  'box': 'Box info',     // Optional
  'rate': '100.00',      // Rate as string
  'discountInt': '5',    // Discount % as string
  'amount': '950.00',    // Final amount as string
}
```

## File Locations

### Mobile (Android/iOS)
- **Downloads Folder** (Android): `/storage/emulated/0/Download/`
- **Documents Folder** (iOS): Application documents directory

### Desktop (Windows/Mac/Linux)
- **Default**: `D:\OneDrive\Desktop\AksharDepo\Bills\{ClientName}\`

File naming convention:
- Debit Note: `DN_{ClientName}_{NoteNo}.pdf`
- Credit Note: `CN_{ClientName}_{NoteNo}.pdf`

## Firestore Collections

### Debit Notes Collection: `Debit_notes`
```dart
{
  'noteNo': String,
  'date': String,
  'billRef': String,
  'reason': String,
  'clientName': String,
  'clientGstin': String,
  'clientAddress': String,
  'clientCPS': String,
  'products': List<Map>,
  'discount': String,
  'discountAmount': String,
  'taxableAmount': String,
  'total': String,
  'sgstAmount': String,
  'cgstAmount': String,
  'igstAmount': String,
  'sgst': String,
  'cgst': String,
  'igst': String,
  'roundOff': String,
  'grandTotal': String,
  'pdfUrl': String (optional),
  'createdAt': Timestamp,
  'updatedAt': Timestamp,
}
```

### Credit Notes Collection: `credit_notes`
(Same structure as Debit Notes)

## Firebase Storage Structure

```
├── debit_notes/
│   └── {noteNo}/
│       └── note_{noteNo}.pdf
└── credit_notes/
    └── {noteNo}/
        └── note_{noteNo}.pdf
```

## Error Handling

The service automatically handles:
- Invalid file paths
- Firebase Storage upload failures (non-critical - PDF still saved locally)
- Firestore write failures (user notified)
- PDF generation errors

User receives feedback via snackbar:
```
✅ Success: "Debit note created successfully!"
❌ Error: "Error: {error message}"
```

## Integration Notes

### Removing Duplicate Logic from UI Screens

The `add_debit_note.dart` and `add_credit_note.dart` screens currently:
1. Call `PdfGenerator.generateAndOpenPdf()` 
2. Manually save to their own Firestore collections

This can be simplified to just use `DebitCreditNotePdfService` which handles both PDF generation and Firestore storage in one call.

### Number Formatting

- Amounts are auto-formatted to 2 decimal places (e.g., "100.50")
- Quantities are truncated to integers in PDF display
- Numbers in words conversion handles Indian numbering (Crore, Lakh, Thousand)

## Key Helper Methods

### `_numberToWords(int number)` → String
Converts numbers to words in Indian format.
```dart
_numberToWords(1234567) 
// → "Twelve Lakh Thirty Four Thousand Five Hundred Sixty Seven"
```

### `convertToWords(String amount)` → String
Converts decimal amounts to words with rupees and paise.
```dart
convertToWords("1234.50")
// → "One Thousand Two Hundred Thirty Four Rupees and Fifty Paise Only"
```

### `_paginateProducts()` → List<List<Map>>
Splits products into pages (25 items per page).

## Future Enhancements

1. **Custom Templates**: Support different note templates
2. **Email Integration**: Auto-email notes to clients
3. **Batch Operations**: Generate multiple notes at once
4. **Custom Branding**: Load company logo dynamically
5. **Note Amendments**: Track note versions and amendments
6. **Digital Signature**: Add e-signature support

## Dependencies

```yaml
dependencies:
  pdf: ^3.x.x
  firebase_storage: ^11.x.x
  cloud_firestore: ^4.x.x
  path_provider: ^2.x.x
  flutter: ^3.x.x
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| PDF not saving on mobile | Ensure WRITE_EXTERNAL_STORAGE permission |
| Firebase upload fails | Check internet connection, Firebase rules |
| Text overflow in PDF | Reduce font sizes or increase table column widths |
| Amounts not showing correctly | Ensure `amount` field is properly calculated before calling service |
| Missing logo | Verify `assets/AksharBill.png` exists in assets folder |

## Migration Guide

To migrate from old implementation:

1. Remove manual PDF generation code
2. Replace with single `DebitCreditNotePdfService.generateAndSaveNote()` call
3. Remove duplicate Firestore save logic
4. Update UI state management if needed

## Example Complete Implementation

See [add_debit_note_refactored.dart](./examples/add_debit_note_refactored.dart) for full example.
