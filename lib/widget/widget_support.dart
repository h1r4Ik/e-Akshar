import 'package:flutter/material.dart';

class AppWidget {
  static TextStyle boldTextFieldStyle() {
    return const TextStyle(
      fontSize: 23.0,
      color: Color(0xFF1A2D90),
      fontWeight: FontWeight.normal,
      fontFamily: 'Poppins',
    );
  }

  static TextStyle headerTextFieldStyle() {
    return const TextStyle(
      fontSize: 18.0,
      color: Color(0xFF1A2D90),
      fontWeight: FontWeight.normal,
      fontFamily: 'Poppins',
    );
  }

    static TextStyle settingTextFieldStyle() {
    return const TextStyle(
      fontSize: 18.0,
      color: Color(0xFF1A2D90),
      fontWeight: FontWeight.w400,
      
    );
  }

  static TextStyle settingsubTextFieldStyle() {
    return const TextStyle(
      fontSize: 14.0,
      color: Color.fromARGB(255, 141, 198, 251),
      fontWeight: FontWeight.w400,
      
    );
  }


  static TextStyle lightTextFieldStyle() {
    return const TextStyle(
      fontSize: 15.0,
      color: Color.fromARGB(255, 126, 128, 138),
      fontWeight: FontWeight.normal,
      fontFamily: 'Poppins',
    );
  }

   static TextStyle subTextFieldStyle() {
    return const TextStyle(
      fontSize: 12.0,
      color: Color.fromARGB(255, 0, 0, 0),
      fontWeight: FontWeight.normal,
      
    );
  }

     static TextStyle hintTextFieldStyle() {
    return const TextStyle(
      fontSize: 16.0,
      color: Color(0xFF1A2D90),
      fontWeight: FontWeight.normal,
      
    );
  }
} 
