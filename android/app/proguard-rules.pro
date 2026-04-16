# Google Play Core Library - Split install (CRITICAL FOR FLUTTER DEFERRED COMPONENTS)
-keep class com.google.android.play.core.** { *; }
-keep interface com.google.android.play.core.** { *; }
-keep enum com.google.android.play.core.** { *; }
-keep class com.google.android.play.core.**$* { *; }
-keep interface com.google.android.play.core.**$* { *; }
-keepclassmembers class com.google.android.play.core.** { *; }
-keepclassmembers interface com.google.android.play.core.** { *; }
-dontwarn com.google.android.play.core.**

# Google ML Kit - Text Recognition and Language Options
-keep class com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.text.***.** { *; }
-keep interface com.google.mlkit.vision.text.** { *; }
-keep enum com.google.mlkit.vision.text.** { *; }
-keep class com.google.mlkit.vision.text.**$* { *; }
-keep class com.google.mlkit.vision.text.**$**$* { *; }
-keepclassmembers class com.google.mlkit.vision.text.** { *; }
-dontwarn com.google.mlkit.vision.text.**

# Google ML Kit - Text Recognition Language-Specific Options (CRITICAL)
-keep class com.google.mlkit.vision.text.chinese.** { *; }
-keep class com.google.mlkit.vision.text.devanagari.** { *; }
-keep class com.google.mlkit.vision.text.japanese.** { *; }
-keep class com.google.mlkit.vision.text.korean.** { *; }
-keep interface com.google.mlkit.vision.text.chinese.** { *; }
-keep interface com.google.mlkit.vision.text.devanagari.** { *; }
-keep interface com.google.mlkit.vision.text.japanese.** { *; }
-keep interface com.google.mlkit.vision.text.korean.** { *; }
-keepclassmembers class com.google.mlkit.vision.text.chinese.** { *; }
-keepclassmembers class com.google.mlkit.vision.text.devanagari.** { *; }
-keepclassmembers class com.google.mlkit.vision.text.japanese.** { *; }
-keepclassmembers class com.google.mlkit.vision.text.korean.** { *; }
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Keep Google ML Kit common classes
-keep class com.google.mlkit.** { *; }
-keep class com.google_mlkit_** { *; }
-keep interface com.google.mlkit.** { *; }
-keep interface com.google_mlkit_** { *; }
-keep enum com.google.mlkit.** { *; }
-keep class com.google.mlkit.**$* { *; }
-keep class com.google_mlkit_**$* { *; }
-keepclassmembers class com.google.mlkit.** { *; }
-keepclassmembers class com.google_mlkit_** { *; }
-dontwarn com.google.mlkit.**
-dontwarn com.google_mlkit_**

# Flutter plugin classes and deferred components
-keep class io.flutter.embedding.engine.deferredcomponents.** { *; }
-keep class io.flutter.** { *; }
-keep interface io.flutter.** { *; }
-keep enum io.flutter.** { *; }
-keep class io.flutter.**$* { *; }
-keepclassmembers class io.flutter.** { *; }

# Keep all enums
-keep enum * { *; }
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Firebase
-keep class com.firebase.** { *; }
-keep class com.google.firebase.** { *; }
-keep interface com.firebase.** { *; }
-keep interface com.google.firebase.** { *; }
-keep class com.firebase.**$* { *; }
-keep class com.google.firebase.**$* { *; }
-keepclassmembers class com.firebase.** { *; }
-keepclassmembers class com.google.firebase.** { *; }

# Syncfusion
-keep class com.syncfusion.** { *; }
-keep interface com.syncfusion.** { *; }

# Keep all native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep Parcelable implementations
-keep class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator *;
}

# Throwable classes
-keep class * extends java.lang.Throwable { *; }
-keepclassmembers class * extends java.lang.Throwable { *; }

# Keep attributes for reflection
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses

# Keep Serializable classes
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# Prevent removal of generics
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes SourceFile,LineNumberTable
-keepattributes *Annotation*
-keepattributes LocalVariableTable,LocalVariableTypeTable

# General optimization
-optimizationpasses 5
-allowaccessmodification
-dontusemixedcaseclassnames
-verbose
