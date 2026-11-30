import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';

import 'package:arclauncher/gradients.dart';
import 'package:arclauncher/providers/wallpaper_service.dart';
import 'package:arclauncher/widgets/cached_blur_backdrop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Minimal ChangeNotifier standing in for [WallpaperService]. The blur
/// snapshot machinery only touches wallpaper, wallpaperRevision,
/// wallpaperVideoFile and gradient, all overridden here; every read of
/// wallpaper is counted so the test can observe the re-bake chain.
class _FakeWallpaperService extends ChangeNotifier implements WallpaperService {
  ImageProvider? wp;
  int rev = 0;
  int wallpaperReads = 0;

  void advanceTo(ImageProvider provider) {
    wp = provider;
    rev++;
    notifyListeners();
  }

  @override
  ImageProvider? get wallpaper {
    wallpaperReads++;
    return wp;
  }

  @override
  int get wallpaperRevision => rev;

  @override
  File? get wallpaperVideoFile => null;

  @override
  FLauncherGradient get gradient => FLauncherGradients.viciousStance;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A solid-color [ImageProvider] built entirely with sync dart:ui calls:
/// the async PNG encode path (toByteData) never completes in this test
/// environment, so snapshots must come from images created via toImageSync.
class _SolidImage extends ImageProvider<ui.Image> {
  final ui.Image image;

  _SolidImage(this.image);

  @override
  Future<ui.Image> obtainKey(ImageConfiguration configuration) async => image;

  @override
  ImageStreamCompleter loadImage(ui.Image key, ImageDecoderCallback decode) {
    return OneFrameImageStreamCompleter(SynchronousFuture<ImageInfo>(ImageInfo(image: key)));
  }

  @override
  bool operator ==(Object other) => other is _SolidImage && identical(other.image, image);

  @override
  int get hashCode => identityHashCode(image);
}

ui.Image _solidImageSync(int r, int g, int b) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 16, 16), ui.Paint()..color = Color.fromARGB(255, r, g, b));
  return recorder.endRecording().toImageSync(16, 16);
}

void main() {
  testWidgets("dock blur snapshot re-bakes on wallpaper revision change", (tester) async {
    final service = _FakeWallpaperService();
    final first = _SolidImage(_solidImageSync(255, 0, 0));
    final second = _SolidImage(_solidImageSync(0, 0, 255));
    service.wp = first;

    await tester.pumpWidget(
      ChangeNotifierProvider<WallpaperService>.value(
        value: service,
        child: const MaterialApp(
          home: Scaffold(
            body: Align(
              child: SizedBox(
                width: 200,
                height: 100,
                child: CachedBlurBackdrop(sigma: 5, child: SizedBox.expand()),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final readsAfterFirstSnapshot = service.wallpaperReads;
    expect(readsAfterFirstSnapshot, greaterThan(0), reason: "first snapshot must read the wallpaper");

    // The Reddit timer advances the wallpaper: new provider, new revision.
    service.advanceTo(second);
    await tester.pumpAndSettle();

    // The staleness build re-reads the revision and the snapshot bake
    // resolves the NEW provider: the read count must grow past the value
    // captured at the first snapshot.
    expect(
      service.wallpaperReads,
      greaterThan(readsAfterFirstSnapshot),
      reason: "the backdrop must re-bake from the new wallpaper after the revision bump",
    );
  });
}
