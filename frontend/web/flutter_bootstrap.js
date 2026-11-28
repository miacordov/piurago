{{flutter_js}}
{{flutter_build_config}}

// Load CanvasKit from this app's own files instead of Google's CDN: on slow
// connections the 5 MB download from the CDN left the page blank for ~30 s.
//
// The service worker is intentionally left unregistered. Flutter's web service
// worker is deprecated and slated for removal (flutter/flutter#156910), and the
// app needs no offline shell, so it is omitted on purpose rather than by mistake.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: "canvaskit/",
  },
});
