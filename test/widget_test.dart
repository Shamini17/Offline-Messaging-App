import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:p2p_chat_app/main.dart';
import 'package:p2p_chat_app/models/message_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory hiveDirectory;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    hiveDirectory = await Directory.systemTemp.createTemp('p2p_chat_app_test_');
    Hive.init(hiveDirectory.path);
    Hive.registerAdapter(MessageAdapter());
    await Hive.openBox<Message>('messages_box');
  });

  tearDownAll(() async {
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  testWidgets('shows nickname setup on first launch', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('Choose a Nickname'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
