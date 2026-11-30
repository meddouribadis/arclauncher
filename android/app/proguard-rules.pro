## Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }
-dontwarn io.flutter.embedding.**
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication

## Projectivy wallpaper provider plugin API (vendored, Apache-2.0)
## Binder parcels are unmarshalled by fully-qualified class name coming from
## provider apps, and Event's CREATOR dispatch resolves subclass CREATOR fields
## reflectively; both break if R8 renames or strips these classes.
-keep class tv.projectivy.plugin.wallpaperprovider.api.** { *; }