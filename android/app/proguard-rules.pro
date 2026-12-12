# JNA native bindings for libsodium (EncryptedMedia, VaultBackupEngine)
-dontwarn java.awt.**
-dontwarn java.beans.**
-keep class com.sun.jna.** { *; }
-keep class * implements com.sun.jna.Library { *; }
-keep class * implements com.sun.jna.Structure { *; }
-keepclassmembers class * extends com.sun.jna.Structure {
    public *;
}
-keep class com.example.snapara_app.storage.SodiumStream { *; }
-keep class com.example.snapara_app.storage.SodiumBackupLib { *; }

# Lazysodium native package
-keep class com.goterl.lazysodium.** { *; }

# SQLCipher native JNI bindings and callbacks
-keep class net.zetetic.database.** { *; }
-keep class net.zetetic.database.sqlcipher.** { *; }

# AndroidX Biometric prompt and authenticator callbacks
-keep class androidx.biometric.** { *; }

# Flutter embedding optional Play Core deferred-components references
-dontwarn com.google.android.play.core.**

# Flutter embedding & Snapara native bridge classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class com.example.snapara_app.MainActivity { *; }
-keep class com.example.snapara_app.PreferencesBridge { *; }
-keep class com.example.snapara_app.storage.** { *; }
