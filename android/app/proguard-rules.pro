# Added to the release build's R8 rules by the Flutter Gradle plugin (it reads this file when it
# exists).

# The Wire gRPC stubs of the core's API (generated from src/main/protos). Wire's
# GrpcClient.create(CoreClient::class) finds the GrpcCoreClient class by name with reflection;
# R8 renamed it in release builds, so those calls failed only in release (hiddify-app#2949, and
# the service's own start without the app). The app builds GrpcCoreClient directly, and this
# keeps the classes so no other use of create() can break the same way.
-keep class com.hiddify.core.api.** { *; }

# Size pass: R8 full-mode keeps for reflection users. The core AAR ships its
# own consumer rules for com.hiddify.core.Native/_Callback; these cover the
# app side (gRPC/Wire stubs, Gson models, WorkManager, home widget, VPN
# service) so minify+shrinkResources cannot break login/connection.
-keep class com.hiddify.hiddify.** { *; }
-keep class io.grpc.** { *; }
-keep class com.squareup.wire.** { *; }
-keep class com.google.gson.** { *; }
-keepattributes Signature, *Annotation*, EnclosingMethod, InnerClasses
-dontwarn io.grpc.**
-dontwarn com.squareup.wire.**
