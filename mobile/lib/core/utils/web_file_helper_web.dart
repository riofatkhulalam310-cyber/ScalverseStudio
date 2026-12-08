import 'dart:async';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

class WebFileHelper {
  /// Opens the browser file picker for an image and compresses it on a Canvas
  /// to a lightweight JPEG Data URL (max 900px, quality 0.72) suitable for API/D1 storage.
  static Future<String?> pickCompressedImageDataUrl() async {
    final completer = Completer<String?>();
    final input = web.document.createElement('input') as web.HTMLInputElement;
    input.type = 'file';
    input.accept = 'image/*';
    input.style.display = 'none';
    web.document.body?.appendChild(input);

    void cleanup() {
      input.remove();
    }

    input.onChange.listen((_) {
      final files = input.files;
      if (files == null || files.length == 0) {
        cleanup();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }

      final file = files.item(0);
      if (file == null) {
        cleanup();
        if (!completer.isCompleted) completer.complete(null);
        return;
      }

      final reader = web.FileReader();
      reader.addEventListener(
        'error',
        ((web.Event _) {
          cleanup();
          if (!completer.isCompleted) completer.complete(null);
        }).toJS,
      );
      reader.addEventListener(
        'load',
        ((web.Event _) {
        final rawDataUrl = (reader.result as JSString?)?.toDart;
        if (rawDataUrl == null || !rawDataUrl.startsWith('data:image/')) {
          cleanup();
          if (!completer.isCompleted) completer.complete(null);
          return;
        }

        final img = web.HTMLImageElement();
        img.onError.listen((_) {
          cleanup();
          if (!completer.isCompleted) completer.complete(rawDataUrl);
        });
        img.onLoad.listen((_) {
          try {
            const maxDim = 900;
            var w = img.naturalWidth > 0 ? img.naturalWidth : img.width;
            var h = img.naturalHeight > 0 ? img.naturalHeight : img.height;
            if (w <= 0 || h <= 0) {
              cleanup();
              if (!completer.isCompleted) completer.complete(rawDataUrl);
              return;
            }
            if (w > maxDim || h > maxDim) {
              if (w >= h) {
                h = ((h * maxDim) / w).round();
                w = maxDim;
              } else {
                w = ((w * maxDim) / h).round();
                h = maxDim;
              }
            }
            final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement;
            canvas.width = w;
            canvas.height = h;
            final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
            if (ctx == null) {
              cleanup();
              if (!completer.isCompleted) completer.complete(rawDataUrl);
              return;
            }
            ctx.drawImage(img, 0, 0, w.toDouble(), h.toDouble());
            final compressed = canvas.toDataURL('image/jpeg', 0.72.toJS);
            cleanup();
            if (!completer.isCompleted) completer.complete(compressed);
          } catch (_) {
            cleanup();
            if (!completer.isCompleted) completer.complete(rawDataUrl);
          }
        });
        img.src = rawDataUrl;
      }).toJS,
      );
      reader.readAsDataURL(file);
    });

    input.click();
    return completer.future;
  }

  static bool downloadTextFile({
    required String filename,
    required String content,
    String mimeType = 'text/csv;charset=utf-8',
  }) {
    try {
      final parts = <JSAny>[content.toJS].toJS;
      final blob = web.Blob(parts, web.BlobPropertyBag(type: mimeType));
      final url = web.URL.createObjectURL(blob);
      final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
      anchor.href = url;
      anchor.download = filename;
      anchor.style.display = 'none';
      web.document.body?.appendChild(anchor);
      anchor.click();
      anchor.remove();
      web.URL.revokeObjectURL(url);
      return true;
    } catch (_) {
      return false;
    }
  }
}
