import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_rating.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbRating renders full, half and empty stars', (tester) async {
    await tester.pumpWidget(_host(const SbRating(rating: 2.5)));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.star_half_rounded), findsOneWidget);
    expect(find.byIcon(Icons.star_border_rounded), findsNWidgets(2));
  });

  testWidgets('SbRating renders an empty rating as all empty stars', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbRating(rating: 0)));
    expect(find.byIcon(Icons.star_border_rounded), findsNWidgets(5));
  });

  testWidgets('SbRating renders a full rating as all full stars', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbRating(rating: 5)));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(5));
  });

  testWidgets('SbRating reports the tapped star index plus one', (
    tester,
  ) async {
    int? tapped;
    await tester.pumpWidget(
      _host(
        SbRating(rating: 0, onRatingChanged: (value) => tapped = value),
      ),
    );
    await tester.tap(find.byIcon(Icons.star_border_rounded).at(3));
    expect(tapped, 4);
  });

  testWidgets('SbRating labels each tappable star for screen readers', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(SbRating(rating: 0, onRatingChanged: (_) {})),
    );
    expect(find.bySemanticsLabel('Rate 3 stars'), findsOneWidget);
  });

  testWidgets('SbRating labels a read-only rating', (tester) async {
    await tester.pumpWidget(_host(const SbRating(rating: 2)));
    expect(find.bySemanticsLabel('3 stars'), findsOneWidget);
  });
}
