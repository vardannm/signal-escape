part of 'city.dart';

extension _Landmarks on _City {
  void background() {
    switch (zone) {
      case 1: // Water, wakes and reflected light between the piers.
        for (int i = 0; i < 720; i++) {
          final x = rand(360), y = rand(468);
          line(
            x,
            y,
            x + 2 + rand(15),
            y,
            i % 4 == 0 ? 0x433fa7b4 : 0x48042239,
            rand(2) + .5,
          );
        }
      case 2:
        const spacing = 28.0;
        for (double i = 0; i < 468; i += spacing) {
          line(0, i, 360, i, 0x38497798, .6);
          line(i, 0, i, 468, 0x38497798, .6);
        }
        for (int i = 0; i < 65; i++) {
          final x = rand(360), y = rand(468);
          line(x, y, x + 18, y, 0x664894b7);
          line(x + 18, y, x + 28, y + 10, 0x664894b7);
          dot(x, y, 1.4, 0xff3a7197);
        }
      case 4:
        for (double x = 0; x < 395; x += 18) at(x, 234, () => rail(540));
      case 5:
        for (int i = 0; i < 470; i++)
          dot(
            rand(360),
            rand(468),
            rand(10) + 2,
            random.nextBool() ? 0x26158f44 : 0x3d092623,
          );
        for (int i = 0; i < 3; i++) {
          final x = 60.0 + i * 114;
          final walk = Path()
            ..moveTo(x, -10)
            ..relativeCubicTo(115, 150, -80, 315, 0, 500);
          surface.drawPath(walk, stroke(const Color(0xff65744c), 7));
        }
      case 6:
        for (double i = 0; i < 460; i += 22) {
          line(0, i, 360, i, 0x470a192c, .7);
          line(i, 0, i, 468, 0x470a192c, .7);
        }
        for (double y = 30; y < 468; y += 134) {
          line(0, y, 360, y, 0x80e8be65, 1.4);
          for (double x = 10; x < 360; x += 114)
            ring(x, y, 33, 0x77ebbe64, 1.5);
        }
      case 0:
      case 3:
      case 7:
      case 8:
        for (int i = 0; i < 500; i++)
          rect(rand(360), rand(468), rand(7) + 1, rand(5) + 1, 0x18020916, 1);
        for (double x = 66; x <= 294; x += 114)
          line(x, 0, x, 468, 0x4014192e, 12);
        for (double y = 100; y <= 368; y += 134)
          line(0, y, 360, y, 0x4014192e, 12);
    }
  }

  void lot(int style) {
    switch (zone) {
      case 0:
        downtown(style);
      case 1:
        harbor(style);
      case 2:
        neon(style);
      case 3:
        oldTown(style);
      case 4:
        depot(style);
      case 5:
        park(style);
      case 6:
        airport(style);
      case 7:
        midtown(style);
      case 8:
        fortress(style);
    }
  }

  void tree(double x, double y, [double size = 1]) {
    dot(x + 3, y + 4, 7 * size, 0x99071720);
    dot(x, y, 7.5 * size, 0xff0f342f);
    dot(x - 1, y - 1, 6.5 * size, random.nextBool() ? 0xff24624a : 0xff286d53);
    dot(x - 2, y - 3, 3.8 * size, 0xff41825d);
    dot(x + 2, y, 2.5 * size, 0xff387654);
  }

  // Stepped glass roofs, lit façades and setback mechanical floors.
  void tower(double w, double h, int tone, int lights) {
    final x = -w / 2, y = -h / 2;
    rect(x + 5, y + 9, w, h, 0x9c050a17, 3);
    rect(x, y, w, h + 6, 0xff0e1323, 2);
    for (int k = 1; k <= 4; k++) {
      for (double u = x + 2; u < -x - 3; u += 4) {
        if (random.nextDouble() < .53)
          rect(u, -y + 1.5 * k - 1, 2.3, .85, lights);
      }
    }
    rect(x, y, w, h, 0xff75829c, 2);
    rect(x + 1, y + 1, w - 2, h - 2, tone, 2);
    rect(x + 4, y + 4, w - 8, h - 8, 0x720c1626, 1);
    line(x + 2, y + 1, -x - 2, y + 1, 0x76c4e9ff);
  }

  void fan(double x, double y) {
    rect(x - 6, y - 5, 13, 13, 0xff101827, 1);
    rect(x - 6, y - 6, 12, 12, 0xff54637b, 1);
    dot(x, y, 4.8, 0xff26344a);
    at(x, y, () {
      for (int i = 0; i < 5; i++) {
        line(0, 0, 2, 3, 0xff566981, 1.8);
        surface.rotate(math.pi * 2 / 5);
      }
    });
  }

  void downtown(int style) {
    rect(-37, -48, 74, 96, 0xff333e50, 7);
    if (style == 0 || style == 5) {
      tower(64, 76, 0xff445977, 0xffd6b77a);
      dot(0, -5, 24, 0xff273748);
      ring(0, -5, 21, 0xff899dad, 1.6);
      at(0, -5, () => word('H', 25, 0xff94aabc));
      for (final x in [-23.0, 23.0]) {
        lamp(x, -29, 0xffff7959);
        lamp(x, 19, 0xff69afff);
      }
    } else if (style == 1 || style == 6) {
      tower(54, 75, 0xff46668c, 0xff67bdfb);
      tower(41, 57, 0xff567da1, 0xff72baf1);
      tower(26, 40, 0xff435a76, 0xffefcc89);
      fan(0, 8);
      line(0, -5, 0, -23, 0xff97adc4, 2);
      lamp(0, -23, 0xffff684b, 14);
      for (int j = 0; j < 5; j++) tree(32, -35 + 16.0 * j, .75);
    } else {
      for (final side in [-1, 1]) {
        at(-4, side * 21.0, () {
          tower(
            55,
            33,
            random.nextBool() ? 0xff354762 : 0xff465573,
            0xffceab76,
          );
          if (side == 1 || style.isEven) {
            fan(-15, 0);
            fan(0, 0);
            for (int i = 0; i < 5; i++)
              rect(11, -8 + 3.0 * i, 9, 1.8, 0xff596e83);
          } else {
            rect(-19, -10, 38, 20, 0xff37809b, 5);
            rect(-16, -7, 32, 14, 0xff224b6c, 4);
            line(-12, -4, 11, -4, 0xff468db3);
          }
        });
      }
      for (int j = 0; j < 3; j++) tree(30, -22 + 23.0 * j, .8);
    }
    lamp(-28, 46, 0xffffbc62, 22);
    lamp(29, -45, 0xff7fc8ff, 17);
  }

  void container(double x, double y, int color) {
    rect(x + 2, y + 3, 31, 13, 0x9f071323, 1);
    rect(x, y, 31, 13, color, 1);
    for (int i = 1; i < 10; i++) rect(x + i * 3, y + 1, 1, 11, 0x48060e1b);
    line(x + 1, y + 1, x + 29, y + 1, 0x6befe5d6);
    rect(x + 28, y + 3, 2, 7, 0x99091a27);
  }

  void harbor(int style) {
    if (style == 3) {
      // A small lighthouse on a stone breakwater.
      for (int i = 0; i < 56; i++) {
        final x = rand(42) - 21, y = rand(58) - 18;
        dot(x, y, 4 + rand(5), [0xff4e696d, 0xff394d56, 0xff617678][i % 3]);
      }
      rect(-7, 15, 14, 48, 0xff8d6b50);
      for (double y = 18; y < 61; y += 5) line(-7, y, 7, y, 0xff513e38);
      dot(5, 7, 21, 0x98081f27);
      dot(0, 0, 21, 0xff263740);
      for (int i = 0; i < 12; i++)
        at(
          0,
          0,
          () => line(0, 12, 0, 19, 0xff8c9892, 2),
          angle: i * math.pi / 6,
        );
      dot(0, 0, 16, 0xffba4640);
      ring(0, 0, 12, 0xffe4d5bc, 4);
      dot(0, 0, 8, 0xff592e38);
      dot(0, 0, 5, 0xfffbeaba);
      halo(surface, Offset.zero, 34, const Color(0xadffcf78));
      poly([-3, -2, -17, -60, 16, -61, 4, -2], 0x38ffde88);
    } else if (style == 0 || style == 6) {
      at(0, 0, () {
        // Mooring pier and launch with a pointed bow, cabin and stern deck.
        rect(-32, -54, 7, 93, 0xff745946, 1);
        for (double y = -50; y < 42; y += 5) line(-32, y, -25, y, 0xffad8562);
        for (final y in [-20.0, 20.0]) {
          line(-29, y, -10, y * .75, 0xffb29d77);
          lamp(-28, y, 0xfff3d599, 9);
        }
        at(
          0,
          0,
          () {
            for (final side in [-1, 1]) {
              line(side * 17, -23, side * 20, 12, 0x7594dbea, 1.5);
              line(side * 19, 11, side * 16, 26, 0x645cb9cf, 2);
            }
            poly([
              0,
              -44,
              15,
              -21,
              15,
              33,
              11,
              39,
              -11,
              39,
              -15,
              33,
              -15,
              -21,
            ], 0xff0b2332);
            poly([
              0,
              -42,
              13,
              -20,
              13,
              31,
              10,
              36,
              -10,
              36,
              -13,
              31,
              -13,
              -20,
            ], 0xffafc5c6);
            poly([0, -36, 10, -17, 10, 29, -10, 29, -10, -17], 0xff496978);
            rect(-9, -12, 18, 19, 0xffd0d9d2, 4);
            rect(-7, -11, 14, 7, 0xff163146, 2);
            rect(-8, 11, 16, 11, 0xffb67b47, 1);
            line(-5, 0, 5, 0, 0xff607886, 2);
            lamp(0, -29, 0xffb5f6ff, 14);
          },
          angle: style == 6 ? .13 : -.08,
          scale: style == 0 ? 1 : .76,
        );
      }, angle: style == 6 ? math.pi : 0);
    } else if (style != 5 && style != 9) {
      rect(-34, -47, 68, 94, 0xff172b35, 4);
      rect(-32, -46, 64, 89, 0xff47545b, 3);
      if (style == 1 || style == 7) {
        for (int k = 0; k < 7; k++) rect(-29, -41 + 12.0 * k, 7, 6, 0xff253a48);
        for (int k = 0; k < 4; k++)
          container(
            -9,
            -36 + 19.0 * k,
            [0xffb6533f, 0xff296c83, 0xffb0813e, 0xff317282][k],
          );
      } else {
        rect(-27, -40, 54, 80, 0xff334956);
        dot(-8, 10, 19, 0xff162532);
        ring(-8, 10, 17, 0xffb68236, 3);
        at(-8, 10, () {
          rect(-6, -57, 12, 70, 0xff71522f);
          for (int i = 0; i < 7; i++)
            line(-5, -55 + 9.0 * i, 5, -46 + 9.0 * i, 0xfff0b456, 2);
          for (final x in [-6.0, 6.0]) line(x, -57, x, 13, 0xffefac41, 2);
          rect(-12, 2, 24, 19, 0xffc38c39, 2);
          rect(-9, 5, 17, 6, 0xff28343d);
          lamp(0, -56, 0xffffc46c);
        }, angle: .51);
      }
      lamp(-29, 39, 0xff61f0e4);
    }
  }

  void neon(int style) {
    final pink = style.isEven ? 0xffff52cd : 0xff48d4ff;
    final blue = style.isEven ? 0xff48d4ff : 0xffff52cd;
    halo(surface, Offset.zero, 68, Color(pink).withAlpha(62));
    if (style == 0 || style == 5) {
      for (int i = 0; i < 3; i++) {
        final r = 35.0 - i * 6;
        dot(0, 5 - i * 5, r, 0xff140e2a);
        ring(0, 1 - i * 5, r - 1, i == 1 ? blue : pink, 1.6);
        ring(0, 1 - i * 5, r - 4, 0xff503052, 2);
      }
      poly([6, -27, -10, -6, -2, -6, -6, 8, 11, -14, 3, -14], pink);
      halo(surface, const Offset(0, -9), 23, Color(pink).withAlpha(80));
    } else {
      tower(62, 75, 0xff402653, pink);
      for (int k = 0; k < 6; k++)
        line(-26, -31 + k * 11.0, 25, -31 + k * 11.0, 0xff48284e, 2);
      line(-30, 35, -30, -36, pink, 2);
      line(30, -36, 30, 35, blue, 2);
      line(-30, -36, 30, -36, pink, 1.5);
      for (final x in [-29.0, 29.0]) lamp(x, -33, pink, 20);
      if (style < 4) {
        at(0, -3, () {
          rect(-25, -13, 50, 26, 0xff100d25, 4);
          line(-20, 10, 20, 10, pink, 1.5);
          const signs = [
            'NOVA',
            'NITE',
            'LUX',
            'ECHO',
            'VOID',
            'GLOW',
            'VOLT',
            'FIZZ',
          ];
          word(
            signs[(style -
                    1 +
                    (index % perDistrict) +
                    (mission.pickup == null ? 0 : 5)) %
                signs.length],
            17,
            blue,
          );
        }, angle: -.14);
      } else {
        tower(32, 55, 0xff62345f, blue);
        fan(0, -15);
        for (int i = 0; i < 5; i++) rect(-10, -4 + 5.0 * i, 20, 2, pink);
      }
    }
  }

  void oldTown(int style) {
    rect(-38, -50, 76, 100, 0xff80604b, 6);
    if (style == 3) {
      // Rows of striped awnings and strings of lights over the market.
      for (final x in [-30.0, 9.0]) {
        for (int k = 0; k < 4; k++) {
          final y = -40 + k * 21.0;
          rect(x + 1, y + 3, 22, 16, 0xff39242a, 1);
          rect(x, y, 22, 16, 0xffdeaf7e, 1);
          for (int i = 0; i < 4; i++)
            rect(
              x + i * 6.0,
              y,
              3.5,
              16,
              k.isEven ? 0xffb34431 : 0xff3d7167,
              1,
            );
          line(x, y + 3, x + 21, y + 3, 0x6afff1aa);
        }
      }
      for (double y = -33; y <= 36; y += 17) {
        line(-14, y - 4, 14, y + 3, 0xff49262a);
        for (int i = -1; i <= 1; i++) lamp(i * 8, y + i * 2, 0xffffc464, 12);
      }
    } else if (style == 0 || style == 6) {
      for (int k = 0; k < 8; k++) {
        at(
          0,
          0,
          () => line(0, 10, 0, 40, 0xff977756, 4),
          angle: math.pi * k / 4,
        );
      }
      dot(0, 0, 26, 0xff534338);
      ring(0, 0, 24, 0xffb99461, 3);
      dot(0, 0, 20, 0xff315666);
      ring(0, 0, 16, 0xff558385, 1.5);
      dot(0, 0, 10, 0xffb79463);
      dot(0, 0, 7, 0xff799a91);
      dot(0, 0, 3, 0xffeacf88);
      for (final x in [-25.0, 25.0])
        for (final y in [-36.0, 36.0]) tree(x, y, 1.3);
    } else if (style == 1 || style == 8) {
      rect(-27, -40, 54, 85, 0xff503337, 4);
      rect(-25, -39, 50, 77, 0xff99533a, 4);
      for (int i = 0; i < 14; i++)
        line(-23, -37 + i * 5, 23, -37 + i * 5, 0xff6a3630);
      dot(0, 4, 25, 0xff433237);
      dot(0, -2, 24, 0xff397370);
      ring(0, -2, 21, 0xff76a28a, 2);
      for (int i = 0; i < 8; i++)
        at(
          0,
          -2,
          () => line(0, -22, 0, 0, 0xff214c4c, 2),
          angle: i * math.pi / 4,
        );
      dot(0, -2, 7, 0xffd2a854);
      lamp(0, -2, 0xffffd589);
    } else {
      for (int i = 0; i < 3; i++) {
        final y = i * 30.0 - 43;
        rect(-32, y + 4, 52, 25, 0xff3d2827, 2);
        rect(-32, y, 52, 24, i == 1 ? 0xffa45737 : 0xff864639, 2);
        for (int j = 1; j < 13; j++)
          line(-32 + j * 4.0, y + 1, -32 + j * 4.0, y + 22, 0x42250509);
        poly([-31, y + 12, 19, y + 12, 19, y + 24, -31, y + 24], 0x670f101a);
        line(-31, y + 12, 19, y + 12, 0xffd48a54, 1.6);
        rect(-25, y + 3, 5, 6, 0xff613c32);
        rect(-26, y + 2, 5, 5, 0xffcd875f);
        tree(29, y + 10, .9);
        lamp(17, y + 22, 0xffffb354, 15);
      }
    }
  }

  void rail(double length) {
    for (double y = -length / 2; y < length / 2; y += 6)
      rect(-8, y, 16, 3, 0xff2a2223);
    for (final x in [-5.0, 5.0]) {
      line(x, -length / 2, x, length / 2, 0xff211e22, 3);
      line(x - 1, -length / 2, x - 1, length / 2, 0xff896f5a);
    }
  }

  void depot(int style) {
    if (style == 1 || style == 4) {
      rect(-31, -44, 62, 88, 0xff342c2d);
      for (final y in [-21.0, 21.0]) {
        dot(3, y + 4, 20, 0xff1a161b);
        dot(0, y, 20, 0xff746054);
        ring(0, y, 18, 0xff9e8575, 1.3);
        ring(0, y, 13, 0xff52423c, 2);
        dot(0, y, 6, 0xff413336);
        line(0, y, 25, y, 0xffc68a4e, 2.5);
      }
      line(25, -21, 25, 21, 0xffc68a4e, 2.5);
      return;
    }
    for (int k = 0; k < 3; k++) {
      if (k == style % 3 && style > 2) continue;
      at(-18 + 18.0 * k, rand(25) - 12, () {
        rail(128);
        final paint = [
          0xff984f3d,
          0xff506475,
          0xff946536,
          0xff5d6d5a,
        ][(style + k) % 4];
        for (final y in [-44.0, 0.0, 44.0]) {
          rect(-7, y - 19, 15, 39, 0xff16141a, 1);
          if (k == 1 && style == 0 && y == 0) {
            rect(-6, y - 19, 12, 37, 0xffcc7932, 2);
            rect(-5, y - 14, 10, 6, 0xff271e28, 1);
            lamp(0, -19, 0xfffee1a1, 18);
            for (int i = 0; i < 5; i++)
              line(-4, -4 + i * 3.0, 4, -4 + i * 3.0, 0xff472c25);
          } else {
            at(0, y, () => container(-16, -6, paint), angle: math.pi / 2);
          }
        }
      });
    }
  }

  void park(int style) {
    if (style == 3) {
      // A copper bandstand framed by a circular path and blossom trees.
      ring(0, 0, 29, 0xff9b9060, 6);
      dot(3, 6, 24, 0xff142b29);
      for (int i = 0; i < 8; i++) {
        at(0, 0, () {
          poly([0, 0, -9, -22, 9, -22], i.isEven ? 0xffa25c45 : 0xffcf8759);
          line(0, 0, 9, -22, 0xff713c32, 1.5);
          lamp(9, -22, 0xfff7c674, 8);
        }, angle: math.pi * i / 4);
      }
      dot(0, 0, 6, 0xff733f31);
      dot(-1, -1, 4, 0xffffd49a);
      for (final side in [-1.0, 1.0]) {
        tree(12 * side, 39 * side, 1.24);
        tree(-9 * side, 37 * side, 1.4);
      }
    } else if (style == 0 || style == 8) {
      final pond = Path()
        ..moveTo(-32, -12)
        ..cubicTo(-42, -56, 35, -56, 26, -17)
        ..cubicTo(15, 7, 46, 6, 26, 37)
        ..cubicTo(5, 59, -37, 28, -21, 12)
        ..close();
      surface.drawPath(pond, stroke(const Color(0xff638362), 6));
      surface.drawPath(pond, fill(const Color(0xff126373)));
      for (int i = 0; i < 12; i++) {
        final x = rand(25) - 16, y = rand(56) - 28;
        line(x, y, x + 8, y, 0xff398a86);
      }
      at(0, 0, () {
        rect(-34, -6, 66, 16, 0xff163639);
        rect(-34, -7, 65, 12, 0xffac784f);
        for (double x = -32; x < 30; x += 5) line(x, -6, x, 4, 0xff725a3a);
        line(-34, -7, 31, -7, 0xffd09154, 2);
      }, angle: -.27);
    } else if (style == 1 || style == 7) {
      rect(-25, -42, 50, 84, 0xff15372e, 4);
      rect(-23, -40, 46, 80, 0xff438151, 3);
      for (int i = 0; i < 5; i++) rect(-23, -40 + i * 16.0, 46, 8, 0xff397446);
      surface.drawRect(
        const Rect.fromLTWH(-20, -36, 40, 72),
        stroke(const Color(0x9eddf1b4), 1),
      );
      ring(0, 0, 8, 0x9eddf1b4);
      line(-20, 0, 20, 0, 0x9eddf1b4);
      for (final y in [-1, 1]) {
        surface.drawRect(
          Rect.fromLTWH(-12, y < 0 ? -36 : 24, 24, 12),
          stroke(const Color(0x9eddf1b4), 1),
        );
        line(-6, y * 38.0, 6, y * 38.0, 0xffa5b495, 3);
      }
    } else {
      for (int k = 0; k < 23; k++)
        tree(rand(58) - 29, rand(85) - 42, .8 + rand(1));
    }
    for (int i = 0; i < 16; i++) {
      final x = (i.isOdd ? 1 : -1) * (29 + rand(6)), y = rand(92) - 46;
      tree(x, y, .7 + rand(.85));
      if (i % 4 == 0) {
        dot(x - 2, y - 4, 4, 0xffb5757b);
        dot(x + 1, y - 6, 3, 0xffe09d92);
      }
    }
  }

  void jet() {
    final shape = Path()
      ..moveTo(0, -43)
      ..quadraticBezierTo(5, -41, 5, -11)
      ..lineTo(34, 7)
      ..lineTo(34, 12)
      ..lineTo(5, 5)
      ..lineTo(3, 26)
      ..lineTo(14, 35)
      ..lineTo(14, 38)
      ..lineTo(0, 35)
      ..lineTo(-14, 38)
      ..lineTo(-14, 35)
      ..lineTo(-3, 26)
      ..lineTo(-5, 5)
      ..lineTo(-34, 12)
      ..lineTo(-34, 7)
      ..lineTo(-5, -11)
      ..quadraticBezierTo(-5, -41, 0, -43)
      ..close();
    surface.drawPath(
      shape.shift(const Offset(4, 5)),
      fill(const Color(0x9a0b1323)),
    );
    for (final x in [-13.0, 13.0]) {
      rect(x - 3, -10, 6, 15, 0xff7097af, 2);
      rect(x - 3, -9, 6, 3, 0xff1a3347, 2);
    }
    surface.drawPath(shape, fill(const Color(0xffafc3d2)));
    line(-3, -29, 3, -29, 0xff2a485e, 2.5);
    line(0, 22, 0, 37, 0xff286599, 4);
    line(2, -23, 2, 15, 0x9b6d95b2, 2);
    lamp(-33, 8, 0xfffe654b);
    lamp(33, 8, 0xff53f1cd);
  }

  void airport(int style) {
    switch (style) {
      case 0:
      case 3:
      case 5:
      case 8:
        at(
          0,
          0,
          jet,
          angle: style == 0 ? 0.0 : math.pi + .16,
          scale: style == 0 ? 1 : .87,
        );
      case 1:
      case 6:
      case 9:
        rect(-26, -65, 52, 130, 0xff1d2e43);
        for (final x in [-23.0, 23.0]) {
          line(x, -60, x, 60, 0xff76899c, 1.3);
          for (double y = -46; y <= 46; y += 15) lamp(x, y, 0xff7db5fd, 9);
          for (int j = 1; j < 5; j++)
            rect(x.sign * 4.5 * j - 1, -37, 2.8, 15, 0xff7e8ca4);
        }
        word(
          ['27', '04', '15', '09', '33'][index % perDistrict],
          17,
          0xff9bacbd,
        );
        rect(-1, 20, 2, 18, 0xff92a3b2);
      default:
        for (final y in [-23.0, 23.0]) {
          at(-4, y, () {
            tower(55, 35, 0xff537692, 0xff80c7ff);
            for (int i = -4; i <= 4; i++) rect(i * 5.0, -14, 2, 28, 0xff466782);
            rect(-23, -13, 46, 3, 0xff658ca8);
            lamp(-23, 18, 0xffb2e9ff, 16);
          });
        }
    }
  }

  void midtown(int style) {
    if (style == 0 || style == 3 || style == 8) {
      rect(-34, -43, 68, 91, 0xff150e21, 24);
      rect(-34, -47, 68, 90, 0xff6b4053, 24);
      rect(-30, -43, 60, 82, 0xff21192e, 21);
      rect(-25, -38, 50, 72, 0xff493551, 19);
      rect(-21, -33, 42, 62, 0xff20172e, 17);
      for (final side in [-1, 1]) {
        for (int i = -3; i <= 3; i++) lamp(31.0 * side, i * 7.0, 0xffffae45, 6);
      }
      at(0, -3, () {
        rect(-32, -11, 64, 24, 0xff391e31, 3);
        line(-30, -10, 30, -10, 0xfff39644, 1.5);
        line(-30, 11, 30, 11, 0xfff39644, 1.5);
        const fronts = ['RITZ', 'SHOW', 'DIVA', 'OPAL', 'STAR', 'JAZZ', 'CLUB'];
        word(
          fronts[(index % perDistrict +
                  (style == 0
                      ? 0
                      : style == 3
                      ? 1
                      : 2)) %
              fronts.length],
          18,
          0xffffce86,
        );
      }, angle: -.1);
    } else if (style == 1 || style == 5 || style == 7) {
      rect(-36, -47, 72, 94, 0xff473747, 5);
      rect(-34, -45, 68, 90, 0xff251e30, 5);
      for (final side in [-1, 1]) {
        for (int j = 0; j < 6; j++) {
          line(
            side * 32.0,
            -38 + 15.0 * j,
            side * 10.0,
            -38 + 15.0 * j,
            0xff614e62,
          );
          if (random.nextBool() || style == 1) {
            final y = -35 + j * 15.0;
            rect(
              side * 21.0 - 10,
              y,
              20,
              10,
              random.nextBool() ? 0xffbb7a2a : 0xff855991,
              3,
            );
            rect(side * 21.0 - 6, y + 1, 12, 8, 0xff251c2b, 2);
            rect(side * 21.0 - 3, y + 1, 6, 8, 0xffb18e7b, 1);
          }
        }
      }
    } else {
      tower(61, 76, 0xff71405c, 0xffffb347);
      tower(42, 55, 0xff524164, 0xffcb90ed);
      for (final x in [-1, 1]) {
        line(18.0 * x, -23, 18.0 * x, 23, 0xffd58c76, 1.5);
        lamp(19.0 * x, -24, 0xffff9d5c, 16);
      }
      for (double y = -14; y < 20; y += 9) rect(-12, y, 24, 4, 0xff90578e, 1);
    }
  }

  void fortress(int style) {
    rect(-37, -46, 74, 92, 0xff201924, 4);
    rect(-33, -42, 66, 84, 0xff4a3436, 3);
    for (int j = 0; j < 7; j++) {
      for (final x in [-1, 1]) {
        rect(x * 30.0 - 3, -38 + j * 11.0, 6, 9, 0xff805349, 1);
      }
    }
    if (style == 3) {
      for (final side in [-1.0, 1.0]) {
        at(0, side * 16, () {
          rect(-22, -13, 44, 26, 0xff291c27, 3);
          rect(-19, -11, 38, 22, 0xff5d5548, 3);
          for (final y in [-9.0, 7.0]) rect(-16, y, 32, 3, 0xff352d2a);
          rect(-10, -6, 18, 12, 0xff8b7957, 3);
          line(6, 0, 22, 0, 0xffaa9472, 3);
          lamp(20, 0, 0xfffd6550, 9);
        }, angle: side == 1 ? 0 : math.pi);
      }
    } else if (style == 0 || style == 6) {
      dot(0, 0, 24, 0xff221b25);
      ring(0, 0, 21, 0xff925651, 2);
      at(0, 0, () {
        surface.drawArc(
          const Rect.fromLTWH(-20, -20, 40, 40),
          -1,
          2,
          true,
          fill(const Color(0x7dd94846)),
        );
        for (final r in [8.0, 15.0]) ring(0, 0, r, 0xff744143);
        line(0, 0, 12, -16, 0xffea6350, 2);
        lamp(0, 0, 0xffff6952);
        dot(10, 0, 1.5, 0xffef9d57);
      }, angle: rand(math.pi * 2));
    } else {
      tower(40, 60, 0xff724945, 0xffff453f);
      for (final y in [-16.0, 13.0]) {
        rect(-14, y - 10, 28, 20, 0xff35282c, 2);
        for (int k = 0; k < 5; k++)
          line(-10, y - 6 + k * 3.0, 10, y - 6 + k * 3.0, 0xff5e4542, 1.5);
      }
    }
    for (final y in [-1, 1]) {
      for (int i = -3; i <= 3; i++)
        line(i * 6.0 - 2, 37.0 * y, i * 6.0 + 1, 42.0 * y, 0xffbc7347, 2);
      lamp(31.0 * y, 42.0 * y, 0xffff353f, 26);
    }
  }
}
