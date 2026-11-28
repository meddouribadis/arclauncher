/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async';
import 'dart:typed_data';

import 'package:arclauncher/flauncher_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  test("homePressed uses the existing method channel", () async {
    var presses = 0;
    FLauncherChannel.setHomePressedHandler(() => presses++);
    final reply = Completer<ByteData?>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      'me.efesser.flauncher/method',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('homePressed'),
      ),
      reply.complete,
    );
    expect(await reply.future, isNotNull);
    expect(presses, 1);
    FLauncherChannel.setHomePressedHandler(null);
  });

  test("clockChanged dispatches to the registered handler", () async {
    var changes = 0;
    FLauncherChannel.setClockChangedHandler(() => changes++);
    final reply = Completer<ByteData?>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      'me.efesser.flauncher/method',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('clockChanged'),
      ),
      reply.complete,
    );
    expect(await reply.future, isNotNull);
    expect(changes, 1);
    FLauncherChannel.setClockChangedHandler(null);
  });

  test("homePressed and clockChanged dispatch together", () async {
    var presses = 0;
    var changes = 0;
    FLauncherChannel.setHomePressedHandler(() => presses++);
    FLauncherChannel.setClockChangedHandler(() => changes++);

    Future<void> send(String method) async {
      final reply = Completer<ByteData?>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        'me.efesser.flauncher/method',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
        reply.complete,
      );
      expect(await reply.future, isNotNull);
    }

    await send('homePressed');
    await send('clockChanged');
    expect(presses, 1);
    expect(changes, 1);

    FLauncherChannel.setHomePressedHandler(null);
    FLauncherChannel.setClockChangedHandler(null);
  });

  test("getApplications", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "getApplications") {
        return [
          {'packageName': 'me.efesser.flauncher'}
        ];
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    final apps = await fLauncherChannel.getApplications();

    expect(apps, [
      {'packageName': 'me.efesser.flauncher'}
    ]);
  });

  test("launchApp", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    String? packageName;
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "launchApp") {
        packageName = call.arguments as String;
        return;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    await fLauncherChannel.launchApp("me.efesser.flauncher");

    expect(packageName, "me.efesser.flauncher");
  });

  test("openSettings", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    bool called = false;
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "openSettings") {
        called = true;
        return;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    await fLauncherChannel.openSettings();

    expect(called, isTrue);
  });

  test("openAppInfo", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    String? packageName;
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "openAppInfo") {
        packageName = call.arguments as String;
        return;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    await fLauncherChannel.openAppInfo("me.efesser.flauncher");

    expect(packageName, "me.efesser.flauncher");
  });

  test("uninstallApp", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    String? packageName;
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "uninstallApp") {
        packageName = call.arguments as String;
        return;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    await fLauncherChannel.uninstallApp("me.efesser.flauncher");

    expect(packageName, "me.efesser.flauncher");
  });

  test("isDefaultLauncher", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "isDefaultLauncher") {
        return true;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    final isDefaultLauncher = await fLauncherChannel.isDefaultLauncher();

    expect(isDefaultLauncher, isTrue);
  });

  test("checkForGetContentAvailability", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "checkForGetContentAvailability") {
        return true;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    final getContentAvailable = await fLauncherChannel.checkForGetContentAvailability();

    expect(getContentAvailable, isTrue);
  });

  test("areMediaPermissionsAvailable", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "areMediaPermissionsAvailable") {
        return true;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    final available = await fLauncherChannel.areMediaPermissionsAvailable();

    expect(available, isTrue);
  });

  test("startAmbientMode", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    bool called = false;
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "startAmbientMode") {
        called = true;
        return;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    await fLauncherChannel.startAmbientMode();

    expect(called, isTrue);
  });

  test("loadWatchNextImage", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    String? contentUri;
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "loadWatchNextImage") {
        contentUri = call.arguments as String;
        return Uint8List.fromList([1, 2, 3]);
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    final bytes = await fLauncherChannel.loadWatchNextImage("content://provider/poster");

    expect(contentUri, "content://provider/poster");
    expect(bytes, [1, 2, 3]);
  });

  test("clearWatchNextImageCache", () async {
    final channel = MethodChannel('me.efesser.flauncher/method');
    bool called = false;
    channel.setMockMethodCallHandler((call) async {
      if (call.method == "clearWatchNextImageCache") {
        called = true;
        return;
      }
      fail("Unhandled method name");
    });
    final fLauncherChannel = FLauncherChannel();

    await fLauncherChannel.clearWatchNextImageCache();

    expect(called, isTrue);
  });
}
