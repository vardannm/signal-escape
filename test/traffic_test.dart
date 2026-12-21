import 'package:flutter_test/flutter_test.dart';
import 'package:night_run/engine.dart';
import 'package:night_run/traffic.dart';

void main() {
  test(
    'Cars moving through each district stay separated through turns and crossings',
    () {
      for (int i = 0; i < districts.length; i++) {
        final city = MenuTraffic(i);
        bool police = false, civilian = false;
        var closest = double.infinity;
        // Cross traffic repeats over twelve waves. A 36-unit gap keeps the
        // diagonal of the car clear, even while both cars are turning.
        for (int frame = 0; frame < 56 * 30; frame++) {
          final cars = city.cars(frame / 30).toList();
          for (final (j, car) in cars.indexed) {
            if (car.at.dx < 0 ||
                car.at.dx > 360 ||
                car.at.dy < 0 ||
                car.at.dy > 468)
              continue;
            if (car.police) {
              police = true;
            } else {
              civilian = true;
            }
            for (int k = j + 1; k < cars.length; k++) {
              final gap = (car.at - cars[k].at).distance;
              if (gap < closest) closest = gap;
            }
          }
        }
        expect(closest, greaterThan(36), reason: districts[i]);
        expect(police && civilian, isTrue, reason: districts[i]);
      }
    },
  );
}
