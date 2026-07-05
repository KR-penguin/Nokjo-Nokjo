import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nokjo_nokjo/main.dart';

Future<void> _pumpAppOnPhone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const NokjoNokjoApp());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('녹조녹조 앱이 기본 화면을 렌더링한다', (WidgetTester tester) async {
    await _pumpAppOnPhone(tester);

    expect(find.text('녹조녹조'), findsOneWidget);
    expect(find.text('오늘의 녹조 정도'), findsOneWidget);
    expect(find.text('7일 예보'), findsOneWidget);
    expect(find.text('1일 뒤'), findsOneWidget);
    expect(find.text('대청호'), findsOneWidget);
  });

  testWidgets('메인 화면에 AI 입력 데이터 섹션과 항목들이 표시된다', (WidgetTester tester) async {
    await _pumpAppOnPhone(tester);

    expect(find.text('오늘의 AI 입력 데이터'), findsOneWidget);
    expect(find.text('기상'), findsOneWidget);
    expect(find.text('수질'), findsOneWidget);
    expect(find.text('수문 · 유량'), findsOneWidget);

    // 각 섹션의 첫 번째 chip (가로 스크롤 없이 보이는 위치)
    expect(find.text('수온'), findsOneWidget);
    expect(find.text('총인 (TP)'), findsOneWidget);
    expect(find.text('방류량'), findsOneWidget);
  });

  testWidgets('예보 카드를 탭하면 중앙 표시와 입력 데이터 헤더가 바뀐다',
      (WidgetTester tester) async {
    await _pumpAppOnPhone(tester);

    expect(find.text('오늘의 녹조 정도'), findsOneWidget);
    expect(find.text('오늘의 AI 입력 데이터'), findsOneWidget);

    await tester.tap(find.text('3일 뒤'));
    await tester.pumpAndSettle();

    expect(find.text('3일 뒤 예상'), findsOneWidget);
    expect(find.text('AI 예측 입력값'), findsOneWidget);
  });

  testWidgets('위치를 바꾸면 헤더 위치가 갱신된다', (WidgetTester tester) async {
    await _pumpAppOnPhone(tester);

    await tester.tap(find.text('대청호'));
    await tester.pumpAndSettle();

    expect(find.text('위치 선택'), findsOneWidget);

    await tester.tap(find.text('충주호'));
    await tester.pumpAndSettle();

    expect(find.text('충주호'), findsOneWidget);
    expect(find.text('위치 선택'), findsNothing);
  });

  testWidgets('녹조 예보 생성기는 ±2 범위 내에서 변동한다', (WidgetTester tester) async {
    for (final loc in ['대청호', '충주호', '한강', '낙동강']) {
      for (var seed = 0; seed < 50; seed++) {
        final f = generateForecastForTest(loc, seed);
        expect(f.length, 8);
        for (var i = 0; i < 8; i++) {
          expect(f[i], inInclusiveRange(0, 7));
        }
        for (var i = 1; i < 8; i++) {
          expect((f[i] - f[i - 1]).abs(), lessThanOrEqualTo(2),
              reason: 'loc=$loc seed=$seed forecast=$f');
        }
      }
    }
  });

  test('AI 입력 데이터 생성기는 그럴듯한 범위 내 값을 만든다', () {
    for (final loc in ['대청호', '충주호', '한강', '낙동강']) {
      for (var seed = 0; seed < 25; seed++) {
        for (var day = 0; day < 8; day++) {
          for (var level = 0; level < 8; level++) {
            final d = generateInputDataForTest(
              location: loc,
              refreshSeed: seed,
              dayOffset: day,
              level: level,
            );
            expect(d.waterTemp, inInclusiveRange(10.0, 35.0));
            expect(d.airTemp, inInclusiveRange(10.0, 38.0));
            expect(d.solarRadiation, greaterThanOrEqualTo(0.0));
            expect(d.sunshineHours, greaterThanOrEqualTo(0.0));
            expect(d.windSpeed, greaterThanOrEqualTo(0.0));
            expect(d.rainfall, greaterThanOrEqualTo(0.0));
            expect(d.tp, greaterThanOrEqualTo(0.0));
            expect(d.tn, greaterThanOrEqualTo(0.0));
            expect(d.po4p, greaterThanOrEqualTo(0.0));
            expect(d.ph, inInclusiveRange(5.0, 11.0));
            expect(d.dissolvedOxygen, greaterThanOrEqualTo(0.0));
            expect(d.cod, greaterThanOrEqualTo(0.0));
            expect(d.dischargeRate, greaterThanOrEqualTo(0.0));
            expect(d.inflowRate, greaterThanOrEqualTo(0.0));
            expect(d.flowVelocity, greaterThanOrEqualTo(0.0));
          }
        }
      }
    }
  });

  test('녹조가 심할수록 평균적으로 수온이 더 높고 방류량이 더 적다', () {
    double avgWaterTemp(int level) {
      double sum = 0;
      var n = 0;
      for (final loc in _testLocations) {
        for (var seed = 0; seed < 30; seed++) {
          for (var day = 0; day < 8; day++) {
            final d = generateInputDataForTest(
              location: loc,
              refreshSeed: seed,
              dayOffset: day,
              level: level,
            );
            sum += d.waterTemp;
            n++;
          }
        }
      }
      return sum / n;
    }

    double avgDischarge(int level) {
      double sum = 0;
      var n = 0;
      for (final loc in _testLocations) {
        for (var seed = 0; seed < 30; seed++) {
          for (var day = 0; day < 8; day++) {
            final d = generateInputDataForTest(
              location: loc,
              refreshSeed: seed,
              dayOffset: day,
              level: level,
            );
            sum += d.dischargeRate;
            n++;
          }
        }
      }
      return sum / n;
    }

    expect(avgWaterTemp(7), greaterThan(avgWaterTemp(0)));
    expect(avgDischarge(0), greaterThan(avgDischarge(7)));
  });
}

const _testLocations = ['대청호', '충주호', '한강', '낙동강'];
