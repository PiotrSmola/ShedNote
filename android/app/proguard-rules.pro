# Extra R8 rules for the release build, picked up by the Flutter Gradle plugin. flutter_local_notifications
# stores scheduled notifications with Gson; Gson ships its own rules, these keep its type tokens as a safety net.
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keepattributes Signature
