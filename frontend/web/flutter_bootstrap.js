{{flutter_js}}
{{flutter_build_config}}

// Load CanvasKit from this app's own files instead of Google's CDN: on slow
// connections the 5 MB download from the CDN left the page blank for ~30 s.
_flutter.loader.load({
  config: {
    canvasKitBaseUrl: "canvaskit/",
  },
});
