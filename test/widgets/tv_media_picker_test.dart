import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:arclauncher/widgets/tv_media_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpPicker(WidgetTester tester, {required TvMediaPickerMode mode}) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: TvMediaPicker(mode: mode),
      ),
    );
    await tester.pumpAndSettle();
  }

  void mockChannelMethods() {
    const channel = MethodChannel('me.efesser.flauncher/method');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'areMediaPermissionsAvailable':
        case 'checkMediaPermissions':
          return true;
        case 'getMediaStoreImages':
          return <Map<String, Object>>[];
        case 'getMediaStoreVideos':
          return <Map<String, Object>>[];
        case 'checkForGetContentAvailability':
          return true;
        case 'pickFileViaFileExplorer':
          return 'content://media/external/images/media/42';
      }
      return null;
    });
  }

  tearDown(() {
    const channel = MethodChannel('me.efesser.flauncher/method');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets("empty image picker shows the browse-files tile", (tester) async {
    mockChannelMethods();

    await pumpPicker(tester, mode: TvMediaPickerMode.image);

    expect(find.text("Browse files"), findsOneWidget);
  });

  testWidgets("selecting the browse tile picks a file through the explorer and pops", (tester) async {
    mockChannelMethods();

    final selection = await _pickViaPicker(tester, mode: TvMediaPickerMode.image);

    // The dialog popped with the content URI picked through the file explorer.
    expect(selection?.uri, 'content://media/external/images/media/42');
    expect(selection?.path, isNull);
  });

  testWidgets("video picker keeps the no-videos message without a browse tile", (tester) async {
    mockChannelMethods();

    await pumpPicker(tester, mode: TvMediaPickerMode.video);

    expect(find.text("No videos found on device"), findsOneWidget);
    expect(find.text("Browse files"), findsNothing);
  });
}

Future<TvMediaSelection?> _pickViaPicker(WidgetTester tester, {required TvMediaPickerMode mode}) async {
  TvMediaSelection? selection;
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            selection = await TvMediaPicker.show(context, mode: mode);
          },
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  // TvMediaPicker.show with granted media permissions opens the custom dialog.
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();

  await tester.sendKeyEvent(LogicalKeyboardKey.select);
  await tester.pumpAndSettle();

  return selection;
}
