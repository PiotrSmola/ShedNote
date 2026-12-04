# Release shrinking rules. flutter_local_notifications stores scheduled notifications with Gson, which reads
# generic type information at runtime, so the Gson type tokens must survive R8.
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep public class * implements java.lang.reflect.Type
-keepattributes Signature
