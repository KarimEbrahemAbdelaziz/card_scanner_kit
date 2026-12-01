# Shrinking rules every app using card_scanner_plus_android gets.
#
# ML Kit discovers its components by reflection: MlKitInitProvider instantiates
# each ComponentRegistrar named in the manifest through its no-argument
# constructor. ML Kit's own rules don't keep those constructors, so R8 (full
# mode, the default since AGP 8) removes them, and text recognition then fails
# in release builds with "NoSuchMethodException: ...TextRegistrar.<init> []".
-keep class * implements com.google.firebase.components.ComponentRegistrar {
    public <init>();
}
