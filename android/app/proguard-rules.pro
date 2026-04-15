# Google ML Kit - Text Recognition ProGuard Rules
# Keep ML Kit text recognition classes
-keep class com.google.mlkit.** { *; }
-keep interface com.google.mlkit.** { *; }
-keepclassmembers class com.google.mlkit.** { *; }

# Keep Google ML Kit common classes
-keep class com.google_mlkit_** { *; }
-keep interface com.google_mlkit_** { *; }
-keepclassmembers class com.google_mlkit_** { *; }

# Google Play Core Library - Split install
-keep class com.google.android.play.core.** { *; }
-keep interface com.google.android.play.core.** { *; }
-keepclassmembers class com.google.android.play.core.** { *; }

# Flutter plugin classes
-keep class io.flutter.** { *; }
-keep interface io.flutter.** { *; }
-keepclassmembers class io.flutter.** { *; }

# Keep all enums
-keepclasses enum * { *; }

# Keep model-related classes
-keep class * extends java.lang.Throwable
-keepclassmembers class * extends java.lang.Throwable { *; }

# Firebase
-keep class com.firebase.** { *; }
-keep class com.google.firebase.** { *; }
-keep interface com.firebase.** { *; }
-keep interface com.google.firebase.** { *; }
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
