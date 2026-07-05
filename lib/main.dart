import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const NokjoNokjoApp());
}

class NokjoNokjoApp extends StatelessWidget {
  const NokjoNokjoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '녹조녹조',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
      ),
      home: const HomeScreen(),
    );
  }
}

// ============================================================================
// 데이터 모델
// ============================================================================

class AlgaeLevel {
  final String name;
  final Color color;
  final IconData icon;
  final String description;

  const AlgaeLevel({
    required this.name,
    required this.color,
    required this.icon,
    required this.description,
  });
}

const List<AlgaeLevel> _levels = [
  AlgaeLevel(
    name: '최고',
    color: Color(0xFF1565C0),
    icon: Icons.water_drop_outlined,
    description: '아주 깨끗한 수질입니다',
  ),
  AlgaeLevel(
    name: '좋음',
    color: Color(0xFF0288D1),
    icon: Icons.water_drop,
    description: '깨끗한 수질을 유지하고 있어요',
  ),
  AlgaeLevel(
    name: '양호',
    color: Color(0xFF00ACC1),
    icon: Icons.waves,
    description: '양호한 수질입니다',
  ),
  AlgaeLevel(
    name: '보통',
    color: Color(0xFF66BB6A),
    icon: Icons.eco_outlined,
    description: '보통 수준의 수질이에요',
  ),
  AlgaeLevel(
    name: '나쁨',
    color: Color(0xFFFFB300),
    icon: Icons.eco,
    description: '주의가 필요한 상태입니다',
  ),
  AlgaeLevel(
    name: '상당히 나쁨',
    color: Color(0xFFF57C00),
    icon: Icons.warning_amber_rounded,
    description: '경계가 필요한 상태입니다',
  ),
  AlgaeLevel(
    name: '매우 나쁨',
    color: Color(0xFFE53935),
    icon: Icons.warning_rounded,
    description: '심각한 녹조가 발생했어요',
  ),
  AlgaeLevel(
    name: '최악',
    color: Color(0xFF4A148C),
    icon: Icons.dangerous_rounded,
    description: '매우 심각한 녹조 상태입니다',
  ),
];

const List<String> _locations = [
  '대청호',
  '충주호',
  '소양호',
  '안동호',
  '임하호',
  '합천호',
  '진양호',
  '의암호',
  '한강',
  '낙동강',
  '금강',
  '영산강',
];

/// AI 모델이 사용하는 입력 데이터 (기상 / 수질 / 수문)
class InputData {
  // 기상
  final double waterTemp; // 수온 °C
  final double airTemp; // 기온 °C
  final double solarRadiation; // 일사량 MJ/m²
  final double sunshineHours; // 일조시간 hr
  final double windSpeed; // 풍속 m/s
  final double rainfall; // 강수량 mm

  // 수질
  final double tp; // 총인 mg/L
  final double tn; // 총질소 mg/L
  final double po4p; // 인산염 mg/L
  final double ph; // pH
  final double dissolvedOxygen; // 용존산소 mg/L
  final double cod; // COD mg/L

  // 수문
  final double dischargeRate; // 방류량 m³/s
  final double inflowRate; // 유입량 m³/s
  final double waterLevel; // 수위 m
  final double flowVelocity; // 유속 m/s

  const InputData({
    required this.waterTemp,
    required this.airTemp,
    required this.solarRadiation,
    required this.sunshineHours,
    required this.windSpeed,
    required this.rainfall,
    required this.tp,
    required this.tn,
    required this.po4p,
    required this.ph,
    required this.dissolvedOxygen,
    required this.cod,
    required this.dischargeRate,
    required this.inflowRate,
    required this.waterLevel,
    required this.flowVelocity,
  });
}

class Metric {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  const Metric(this.label, this.value, this.unit, this.icon);
}

// ============================================================================
// 데이터 생성 (시드 기반 결정적 랜덤)
// ============================================================================

List<int> _generateForecast(String location, int refreshSeed) {
  final random = Random(location.hashCode ^ refreshSeed);
  final result = <int>[];
  int current = random.nextInt(8);
  result.add(current);
  for (int i = 0; i < 7; i++) {
    final delta = random.nextInt(5) - 2;
    current = (current + delta).clamp(0, 7);
    result.add(current);
  }
  return result;
}

@visibleForTesting
List<int> generateForecastForTest(String location, int refreshSeed) =>
    _generateForecast(location, refreshSeed);

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// 녹조 레벨에 맞게 그럴듯한 input data 값 생성.
/// 레벨이 높을수록(=녹조가 심할수록) 녹조 발생에 우호적인 환경 값으로 편향됨.
InputData _generateInputData({
  required String location,
  required int refreshSeed,
  required int dayOffset,
  required int level,
}) {
  final seed = location.hashCode ^ refreshSeed ^ (dayOffset * 1009);
  final random = Random(seed);
  final t = level / 7.0; // 0 (최고) ~ 1 (최악)

  double jitter(double range) => (random.nextDouble() - 0.5) * range;
  double pos(double v) => v < 0 ? 0 : v;

  return InputData(
    // 기상: 따뜻하고 햇빛 강하고 바람 약하면 녹조에 우호적
    waterTemp: _lerp(15.0, 30.0, t) + jitter(2.5),
    airTemp: _lerp(17.0, 32.0, t) + jitter(3.5),
    solarRadiation: pos(_lerp(8.0, 26.0, t) + jitter(4.0)),
    sunshineHours: pos(_lerp(4.0, 12.0, t) + jitter(1.5)),
    windSpeed: pos(_lerp(4.5, 1.0, t) + jitter(1.0)),
    rainfall: pos(_lerp(6.0, 0.5, t) + jitter(4.0)),
    // 수질: 영양염류 많고 pH·DO 높을수록 녹조 활성
    tp: pos(_lerp(0.02, 0.30, t) + jitter(0.025)),
    tn: pos(_lerp(1.2, 6.5, t) + jitter(0.6)),
    po4p: pos(_lerp(0.005, 0.18, t) + jitter(0.015)),
    ph: _lerp(7.2, 9.3, t) + jitter(0.3),
    dissolvedOxygen: pos(_lerp(6.5, 12.5, t) + jitter(1.0)),
    cod: pos(_lerp(2.5, 10.5, t) + jitter(1.2)),
    // 수문: 정체될수록(방류량/유속↓) 녹조 위험↑
    dischargeRate: pos(_lerp(480.0, 70.0, t) + jitter(60.0)),
    inflowRate: pos(_lerp(420.0, 90.0, t) + jitter(60.0)),
    waterLevel: _lerp(118.0, 124.0, t) + jitter(6.0),
    flowVelocity: pos(_lerp(0.65, 0.08, t) + jitter(0.08)),
  );
}

@visibleForTesting
InputData generateInputDataForTest({
  required String location,
  required int refreshSeed,
  required int dayOffset,
  required int level,
}) =>
    _generateInputData(
      location: location,
      refreshSeed: refreshSeed,
      dayOffset: dayOffset,
      level: level,
    );

List<Metric> _weatherMetrics(InputData d) => [
      Metric('수온', d.waterTemp.toStringAsFixed(1), '°C', Icons.thermostat),
      Metric('기온', d.airTemp.toStringAsFixed(1), '°C',
          Icons.device_thermostat_outlined),
      Metric('일사량', d.solarRadiation.toStringAsFixed(1), 'MJ/㎡',
          Icons.wb_sunny),
      Metric('일조시간', d.sunshineHours.toStringAsFixed(1), 'h',
          Icons.light_mode_outlined),
      Metric('풍속', d.windSpeed.toStringAsFixed(1), 'm/s', Icons.air),
      Metric('강수량', d.rainfall.toStringAsFixed(1), 'mm', Icons.umbrella),
    ];

List<Metric> _waterQualityMetrics(InputData d) => [
      Metric('총인 (TP)', d.tp.toStringAsFixed(3), 'mg/L',
          Icons.bubble_chart_outlined),
      Metric('총질소 (TN)', d.tn.toStringAsFixed(2), 'mg/L',
          Icons.science_outlined),
      Metric('인산염', d.po4p.toStringAsFixed(3), 'mg/L', Icons.scatter_plot),
      Metric('pH', d.ph.toStringAsFixed(1), '', Icons.opacity),
      Metric('용존산소 (DO)', d.dissolvedOxygen.toStringAsFixed(1), 'mg/L',
          Icons.bubble_chart),
      Metric('COD', d.cod.toStringAsFixed(1), 'mg/L',
          Icons.warning_amber_rounded),
    ];

List<Metric> _hydrologyMetrics(InputData d) => [
      Metric('방류량', d.dischargeRate.toStringAsFixed(0), 'm³/s', Icons.waves),
      Metric('유입량', d.inflowRate.toStringAsFixed(0), 'm³/s',
          Icons.south_east),
      Metric('수위', d.waterLevel.toStringAsFixed(1), 'm', Icons.height),
      Metric('유속', d.flowVelocity.toStringAsFixed(2), 'm/s',
          Icons.shutter_speed),
    ];

// ============================================================================
// UI
// ============================================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _location = _locations[0];
  int _refreshSeed = 0;
  int _selectedIndex = 0;
  late List<int> _forecast;

  @override
  void initState() {
    super.initState();
    _forecast = _generateForecast(_location, _refreshSeed);
  }

  void _refresh() {
    setState(() {
      _refreshSeed = DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
      _forecast = _generateForecast(_location, _refreshSeed);
      _selectedIndex = 0;
    });
  }

  void _changeLocation(String newLocation) {
    setState(() {
      _location = newLocation;
      _forecast = _generateForecast(_location, _refreshSeed);
      _selectedIndex = 0;
    });
  }

  Future<void> _showLocationPicker() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final mq = MediaQuery.of(ctx);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: mq.size.height * 0.7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '위치 선택',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _locations.length,
                    itemBuilder: (context, i) {
                      final loc = _locations[i];
                      final selected = loc == _location;
                      return ListTile(
                        leading: Icon(
                          Icons.location_on,
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey,
                        ),
                        title: Text(
                          loc,
                          style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        trailing: selected
                            ? Icon(
                                Icons.check,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.pop(context, loc),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null && selected != _location) {
      _changeLocation(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final levelIdx = _forecast[_selectedIndex];
    final current = _levels[levelIdx];
    final inputData = _generateInputData(
      location: _location,
      refreshSeed: _refreshSeed,
      dayOffset: _selectedIndex,
      level: levelIdx,
    );

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              current.color,
              Color.lerp(current.color, Colors.black, 0.4)!,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Column(
                    children: [
                      _buildHeader(constraints),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            children: [
                              _buildCenter(current, constraints),
                              const SizedBox(height: 24),
                              _buildInputData(inputData, constraints),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                      _buildForecast(constraints),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------ Header ------

  Widget _buildHeader(BoxConstraints constraints) {
    final horizontalPad = (constraints.maxWidth * 0.05).clamp(12.0, 24.0);
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 12, horizontalPad, 4),
      child: Column(
        children: [
          const Text(
            '녹조녹조',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: GestureDetector(
                  onTap: _showLocationPicker,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on,
                            color: Colors.white, size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _location,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.expand_more,
                            color: Colors.white, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _refresh,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.refresh,
                      color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------ Center (algae level) ------

  Widget _buildCenter(AlgaeLevel current, BoxConstraints constraints) {
    final maxWidth = constraints.maxWidth;
    final maxHeight = constraints.maxHeight;
    final circleSize =
        min(maxWidth * 0.55, maxHeight * 0.4).clamp(150.0, 260.0);
    final iconSize = circleSize * 0.3;
    final labelSize = (circleSize * 0.14).clamp(20.0, 36.0);
    final captionSize = (maxWidth * 0.04).clamp(13.0, 16.0);
    final descSize = (maxWidth * 0.04).clamp(13.0, 16.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Text(
            _selectedIndex == 0 ? '오늘의 녹조 정도' : '$_selectedIndex일 뒤 예상',
            style: TextStyle(color: Colors.white70, fontSize: captionSize),
          ),
          SizedBox(height: circleSize * 0.08),
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: circleSize,
            height: circleSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.28),
                  Colors.white.withValues(alpha: 0.05),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.45),
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(current.icon, size: iconSize, color: Colors.white),
                SizedBox(height: circleSize * 0.05),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      current.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: labelSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: circleSize * 0.08),
          Text(
            current.description,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: descSize,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ------ Input data (AI 입력) ------

  Widget _buildInputData(InputData data, BoxConstraints constraints) {
    final horizontalPad = (constraints.maxWidth * 0.05).clamp(16.0, 24.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                _selectedIndex == 0 ? '오늘의 AI 입력 데이터' : 'AI 예측 입력값',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _MetricSection(
          title: '기상',
          icon: Icons.cloud_outlined,
          metrics: _weatherMetrics(data),
          horizontalPad: horizontalPad,
        ),
        const SizedBox(height: 14),
        _MetricSection(
          title: '수질',
          icon: Icons.science_outlined,
          metrics: _waterQualityMetrics(data),
          horizontalPad: horizontalPad,
        ),
        const SizedBox(height: 14),
        _MetricSection(
          title: '수문 · 유량',
          icon: Icons.water,
          metrics: _hydrologyMetrics(data),
          horizontalPad: horizontalPad,
        ),
      ],
    );
  }

  // ------ Forecast (7-day bottom bar) ------

  Widget _buildForecast(BoxConstraints constraints) {
    final maxWidth = constraints.maxWidth;
    final horizontalPad = (maxWidth * 0.04).clamp(12.0, 20.0);
    final cardSpacing = (maxWidth * 0.02).clamp(6.0, 12.0);
    final visibleCount = maxWidth >= 540 ? 7.0 : 4.2;
    final availableWidth = maxWidth - horizontalPad * 2 - 8;
    final cardWidth =
        ((availableWidth - cardSpacing * (visibleCount - 1)) / visibleCount)
            .clamp(64.0, 110.0);
    final cardHeight = (cardWidth * 1.55).clamp(110.0, 170.0);
    final cardIconSize = (cardWidth * 0.32).clamp(22.0, 36.0);
    final dayFontSize = (cardWidth * 0.16).clamp(11.0, 14.0);
    final nameFontSize = (cardWidth * 0.14).clamp(10.0, 13.0);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.fromLTRB(horizontalPad, 18, horizontalPad, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '7일 예보',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: cardHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              itemCount: 7,
              separatorBuilder: (_, _) => SizedBox(width: cardSpacing),
              itemBuilder: (context, i) {
                final dayIndex = i + 1;
                final level = _levels[_forecast[dayIndex]];
                final selected = _selectedIndex == dayIndex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = dayIndex),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: cardWidth,
                    decoration: BoxDecoration(
                      color: level.color,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.15),
                        width: selected ? 2.5 : 1,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayIndex일 뒤',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: dayFontSize,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: cardHeight * 0.06),
                        Icon(level.icon,
                            color: Colors.white, size: cardIconSize),
                        SizedBox(height: cardHeight * 0.06),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              level.name,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: nameFontSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Helper widgets
// ============================================================================

class _MetricSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Metric> metrics;
  final double horizontalPad;

  const _MetricSection({
    required this.title,
    required this.icon,
    required this.metrics,
    required this.horizontalPad,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Row(
            children: [
              Icon(icon, color: Colors.white70, size: 14),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: horizontalPad - 4),
            itemCount: metrics.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) => _MetricChip(metric: metrics[i]),
          ),
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  final Metric metric;
  const _MetricChip({required this.metric});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 112,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(metric.icon, color: Colors.white70, size: 13),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  metric.label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    metric.value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                ),
              ),
              if (metric.unit.isNotEmpty) ...[
                const SizedBox(width: 3),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    metric.unit,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
