import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rewardbrick_app/screens/dashboard_screen.dart';

void main() {
  testWidgets('dashboard poster displays its configured image', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 160,
            child: BannerCard(
              title: 'Featured rewards',
              subtitle: 'Explore new offers',
              icon: Icons.card_giftcard_rounded,
              accent: Colors.blue,
              imageUrl: 'https://cdn.example.com/poster.jpg',
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets(
      'dashboard home tab shows earning categories and a leaderboard entry point',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Earn diamonds every day'), findsOneWidget);
    expect(find.text('Offerwall offers'), findsNothing);
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('Daily bonus'), findsNothing);
    expect(find.text('View'), findsWidgets);
    expect(find.text('Tap View to see the current rankings.'), findsOneWidget);
    expect(find.text('Susanth Founder'), findsNothing);
    expect(find.text('Playtime'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/illustrations/leaderboard_illustration.png',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Offers').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Surveys'), findsNothing);
    expect(find.text('Games'), findsOneWidget);
    expect(find.text('Tasks'), findsOneWidget);
  });

  testWidgets('profile completed tasks opens the full task history',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.scrollUntilVisible(
      find.text('Completed tasks'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Completed tasks'));
    await tester.pumpAndSettle();

    expect(find.text('No completed tasks yet'), findsOneWidget);
  });

  testWidgets('logout asks for confirmation and No keeps the user signed in',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Profile'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.scrollUntilVisible(
      find.text('Log out'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Log out'));
    await tester.pump();

    expect(find.text('Are you sure you want to log out?'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);

    await tester.tap(find.text('No'));
    await tester.pump();

    expect(find.text('Are you sure you want to log out?'), findsNothing);
    expect(find.text('Log out'), findsOneWidget);
  });
}
