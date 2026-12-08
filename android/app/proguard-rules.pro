# MOVEXA CloudStream extension host.
#
# .cs3 extensions are compiled against exact CloudStream class names and are
# loaded later through PathClassLoader, so R8 must not rename or remove the API
# classes, the app-side shims, or the host entry points.
-keep class com.lagradost.cloudstream3.** { *; }
-keep class com.lynxd.movexa.extensions.** { *; }
-dontwarn com.lagradost.**
-dontwarn org.jetbrains.annotations.**
