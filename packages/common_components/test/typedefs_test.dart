import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppBarBuilder typedef', () {
    PreferredSizeWidget builder(BuildContext context) => AppBar();
    expect(builder, isA<Function>());
  });
}
