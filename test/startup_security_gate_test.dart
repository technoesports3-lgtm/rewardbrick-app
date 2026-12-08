import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rewardbrick_app/main.dart';
import 'package:rewardbrick_app/screens/auth_screen.dart';
import 'package:rewardbrick_app/screens/security_gate_screen.dart';

const MethodChannel _securityChannel = MethodChannel('rewardbrick/security');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_securityChannel, null);
  });

  testWidgets('startup blocks access when Android debug settings are enabled',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_securityChannel, (call) async {
      if (call.method == 'getDeviceSecurityStatus') {
        return {
          'developerOptions': true,
          'usbDebugging': false,
          'mockLocation': false,
          'emulator': false,
          'rooted': false,
          'debuggerAttached': false,
        };
      }
      return null;
    });

    await tester.pumpWidget(const RewardBrickApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(SecurityGateScreen), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets(
      'startup fails closed when the native security probe is incomplete',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_securityChannel, (call) async => {});

    await tester.pumpWidget(const RewardBrickApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('RewardBrick could not finish starting.'), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('startup blocks access when USB debugging is enabled',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_securityChannel, (call) async {
      if (call.method == 'getDeviceSecurityStatus') {
        return {
          'developerOptions': false,
          'usbDebugging': true,
          'mockLocation': false,
          'emulator': false,
          'rooted': false,
          'debuggerAttached': false,
        };
      }
      return null;
    });

    await tester.pumpWidget(const RewardBrickApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(SecurityGateScreen), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('startup continues when both Android debug flags are disabled',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_securityChannel, (call) async {
      if (call.method == 'getDeviceSecurityStatus') {
        return {
          'developerOptions': false,
          'usbDebugging': false,
          'mockLocation': false,
          'emulator': false,
          'rooted': false,
          'debuggerAttached': false,
        };
      }
      return null;
    });

    await tester.pumpWidget(const RewardBrickApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(SecurityGateScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });
}
