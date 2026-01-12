import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseMethods {
  Future<void> addProduct(Map<String, dynamic> productInfo) async {
    await FirebaseFirestore.instance.collection("Inventory").add(productInfo);
  }
}
