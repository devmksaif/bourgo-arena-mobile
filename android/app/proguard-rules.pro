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

# Flutter plugins that use reflection
-keep class com.bourgo.arena.** { *; }
-keep class device_info_plus.** { *; }
-keep class package_info_plus.** { *; }
-keep class shared_preferences_android.** { *; }
-keep class path_provider_android.** { *; }
-keep class sqflite.** { *; }
-keep class image_picker_android.** { *; }
-keep class url_launcher_android.** { *; }
-keep class webview_flutter_android.** { *; }
