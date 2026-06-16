# Flutter wrapper & engine
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Play Store deferred components — not used in direct APK installs
-dontwarn com.google.android.play.core.**

# AndroidX splash screen
-keep class androidx.core.splashscreen.** { *; }

# Kotlin
-keep class kotlin.** { *; }
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**

# Keep annotations that plugins use at runtime
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod
-keepattributes RuntimeVisibleAnnotations
-keepattributes RuntimeInvisibleAnnotations

# Keep R8 from removing generic type info
-keepattributes Exceptions

# JNI — loads libdartjni.so in a static initializer. If R8 renames the class,
# the native library cannot resolve its JNI methods → UnsatisfiedLinkError.
-keep class com.github.dart_lang.jni.** { *; }
-keep class com.github.dart_lang.jni_flutter.** { *; }

# Flutter plugins that use reflection or register via GeneratedPluginRegistrant
# Note: io.flutter.plugins.** covers most Flutter plugins. The three below are
# plugins whose Java package names are NOT under io.flutter.plugins:
-keep class dev.fluttercommunity.plus.device_info.** { *; }
-keep class dev.fluttercommunity.plus.packageinfo.** { *; }
-keep class com.tekartik.sqflite.** { *; }
