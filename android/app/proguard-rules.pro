# MOVEXA extension hosts.
#
# CloudStream `.cs3` plugins and Mihon/Aniyomi `.apk` extensions are compiled
# against exact class names and are loaded later through PathClassLoader/
# DexClassLoader. R8 cannot see those dynamic references, so every API and
# runtime library an extension may link against must keep its original name.
# Without these keeps R8 renamed e.g. AppCompatActivity to `i.n`,
# NiceHttp.Requests to `X1.h`, and ObjectMapper to `Q0.v`; extensions then
# failed at load with NoClassDefFoundError even though the classes existed.
-keep class com.lagradost.** { *; }
-keep class com.lynxd.movexa.extensions.** { *; }
-keep class com.lynxd.movexa.mihon.** { *; }
-keep class com.lynxd.movexa.aniyomi.** { *; }
-keep class eu.kanade.tachiyomi.** { *; }
-keep class uy.kohesive.injekt.** { *; }
-keep class kotlinx.serialization.** { *; }
-keep class org.jsoup.** { *; }

# Runtime libraries exposed to extension dex files. Extensions compile against
# these packages (and CloudStream's library POM brings them to the app at
# runtime), but nothing in MOVEXA references every class. Keep names, members
# and annotations so reflection (Jackson/Kotlin/serialization) also works.
-keep class kotlin.** { *; }
-keep class kotlinx.coroutines.** { *; }
-keep class kotlinx.datetime.** { *; }
-keep class kotlinx.io.** { *; }
-keep class kotlinx.atomicfu.** { *; }
-keep class okhttp3.** { *; }
-keep class okio.** { *; }
-keep class rx.** { *; }
-keep class com.fasterxml.jackson.** { *; }
-keep class com.google.gson.** { *; }
-keep class com.fleeksoft.ksoup.** { *; }
-keep class io.ktor.** { *; }
-keep class org.mozilla.javascript.** { *; }
-keep class org.schabi.newpipe.** { *; }
-keep class dev.whyoleg.cryptography.** { *; }
-keep class androidx.** { *; }
-keep class com.google.android.material.** { *; }
# TensorFlow Lite JNI bridge for the on-device manga upscaler.
-keep class org.tensorflow.lite.** { *; }
-dontwarn org.checkerframework.**

-keepattributes Signature,InnerClasses,EnclosingMethod,*Annotation*,Exceptions
-dontwarn com.lagradost.**
-dontwarn eu.kanade.**
-dontwarn org.jsoup.**
-dontwarn kotlinx.serialization.**
-dontwarn kotlinx.coroutines.**
-dontwarn kotlinx.datetime.**
-dontwarn kotlinx.io.**
-dontwarn okhttp3.**
-dontwarn okio.**
-dontwarn rx.**
-dontwarn com.fasterxml.jackson.**
-dontwarn com.google.gson.**
-dontwarn com.fleeksoft.**
-dontwarn io.ktor.**
-dontwarn org.schabi.**
-dontwarn dev.whyoleg.**
-dontwarn androidx.preference.**
-dontwarn org.jetbrains.annotations.**
# Rhino (via NewPipeExtractor) references desktop-only JavaBeans/JSR-223 APIs.
# These classes do not exist on Android; silence R8's missing-class check.
-dontwarn java.beans.**
-dontwarn javax.script.**
-dontwarn org.mozilla.javascript.**
