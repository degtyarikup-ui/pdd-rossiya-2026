# Keep AppMetrica SDK classes intact when R8 minification is enabled.
-keep class io.appmetrica.analytics.** { *; }
-dontwarn io.appmetrica.analytics.**
