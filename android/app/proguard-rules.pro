# Google ML Kit - Text Recognition ProGuard Rules
# Keep ML Kit text recognition classes
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.text.chinese.** { *; }
-keep class com.google.mlkit.vision.text.devanagari.** { *; }
-keep class com.google.mlkit.vision.text.japanese.** { *; }
-keep class com.google.mlkit.vision.text.korean.** { *; }
-keep class com.google.mlkit.vision.text.latin.** { *; }

# Keep Google ML Kit common classes
-keep class com.google.mlkit.common.** { *; }
-keep class com.google.mlkit.vision.common.** { *; }

# Keep all ML Kit vision classes
-keep class com.google.mlkit.vision.** { *; }

# Keep Flutter plugin classes
-keep class io.flutter.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }

# Prevent removal of generics
-keepattributes Signature

# Keep model-related classes
-keep class * extends java.lang.Throwable
-keep class com.google.android.gms.** { *; }

# Firebase
-keep class com.firebase.** { *; }
-keep class com.google.firebase.** { *; }

# General optimization
-optimizationpasses 5
-allowaccessmodification
-dontusemixedcaseclassnames
