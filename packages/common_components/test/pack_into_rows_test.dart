import 'package:common_components/src/utils/pack_into_rows.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('packIntoRows', () {
    List<double> pack(List<double> widths, {double maxWidth = 101}) =>
        packIntoRows<double>(
          items: widths,
          widthOf: (w) => w,
          maxWidth: maxWidth,
          gap: 10,
        );

    test('pairs a long item with a short one that fits beside it', () {
      // Row width 100: 70 + 10 gap + 20 fits; 60 + 10 + 30 fits.
      expect(pack([20, 30, 60, 70]), [70, 20, 60, 30]);
    });

    test('puts single-item rows after full rows', () {
      // 95 cannot share a row; 40 + 10 + 40 can.
      expect(pack([40, 95, 40]), [40, 40, 95]);
    });

    test('keeps every item exactly once', () {
      final widths = <double>[12, 80, 33, 47, 5, 99, 61, 20];
      final packed = pack(widths);
      expect(packed..sort(), List.of(widths)..sort());
    });

    test('returns items unchanged when width is unbounded', () {
      final widths = <double>[20, 70, 30];
      expect(pack(widths, maxWidth: double.infinity), widths);
    });
  });
}
