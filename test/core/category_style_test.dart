import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/theme/category_style.dart';

/// Tests for [CategoryStyle]: canonical screenshot and expense taxonomies,
/// padding-trimmed labels, declared display order and brightness-aware
/// container colors.
void main() {
  test('screenshot styles resolve canonical labels and trim padding', () {
    expect(screenshotCategoryStyle('Payments').icon, Icons.payments_rounded);
    expect(
      screenshotCategoryStyle('  Travel Tickets ').icon,
      Icons.flight_rounded,
    );
    expect(screenshotCategoryStyle(null).icon, Icons.folder_rounded);
    expect(screenshotCategoryStyle('   ').icon, Icons.folder_rounded);
    expect(screenshotCategoryStyle('Unknown').icon, Icons.folder_rounded);
  });

  test('expense styles are a separate taxonomy with the same fallback', () {
    expect(expenseCategoryStyle('Food').icon, Icons.restaurant_rounded);
    expect(expenseCategoryStyle(' Healthcare ').icon, Icons.medical_services_rounded);
    expect(expenseCategoryStyle('Payments').icon, Icons.folder_rounded);
    expect(expenseCategoryStyle(null).icon, Icons.folder_rounded);
  });

  test('label lists follow the declared display order', () {
    expect(screenshotCategoryLabels.first, 'Payments');
    expect(screenshotCategoryLabels.last, 'Other');
    expect(expenseCategoryLabels.first, 'Food');
    expect(expenseCategoryLabels.last, 'Other');
    expect(screenshotCategoryLabels.toSet().length, screenshotCategoryLabels.length);
    expect(expenseCategoryLabels.toSet().length, expenseCategoryLabels.length);
  });

  test('container and on-container colors adapt to brightness', () {
    final style = screenshotCategoryStyle('Payments');
    expect(style.containerColor().a, closeTo(0.16, 0.001));
    final darkInk = style.onContainerColor(Brightness.dark);
    final lightInk = style.onContainerColor(Brightness.light);
    expect(darkInk, style.color);
    expect(lightInk, isNot(style.color));
    expect(style.withColor(Colors.red).icon, style.icon);
    expect(style.withColor(Colors.red).color, Colors.red);
  });
}
