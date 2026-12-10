# MOVEXA extension hosts.
#
# CloudStream `.cs3` plugins and Mihon `.apk` extensions are compiled against
# exact class names and are loaded later through PathClassLoader/DexClassLoader,
# so R8 must not rename or remove the API classes, the app-side shims, or the
# host entry points.
-keep class com.lagradost.cloudstream3.** { *; }
-keep class com.lynxd.movexa.extensions.** { *; }
-keep class com.lynxd.movexa.mihon.** { *; }
-keep class eu.kanade.tachiyomi.** { *; }
-keep class uy.kohesive.injekt.** { *; }
-keep class kotlinx.serialization.** { *; }
-keep class org.jsoup.** { *; }
-keepattributes Signature,InnerClasses,EnclosingMethod
-dontwarn com.lagradost.**
-dontwarn eu.kanade.**
-dontwarn org.jsoup.**
-dontwarn kotlinx.serialization.**
-dontwarn org.jetbrains.annotations.**
