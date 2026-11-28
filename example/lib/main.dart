import 'dart:math' as math;

import 'package:flutter_roulette/flutter_roulette.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: RouletteDemoPage());
  }
}

/// 예제용 보상. 라이브러리는 어떤 타입이든 받는다 (제네릭 T).
class Reward {
  const Reward(this.name, this.amount);

  final String name;
  final int amount;

  @override
  bool operator ==(Object other) => other is Reward && other.name == name && other.amount == amount;

  @override
  int get hashCode => Object.hash(name, amount);
}

/// 같은 보상(Point 100)이 두 칸에 있다 → 둘 중 하나에 랜덤으로 멈춘다
const _rewards = [
  Reward('Point', 100),
  Reward('Coupon', 1),
  Reward('Point', 500),
  Reward('Ticket', 3),
  Reward('Point', 100),
  Reward('Coupon', 2),
];

class RouletteDemoPage extends StatefulWidget {
  const RouletteDemoPage({super.key});

  @override
  State<RouletteDemoPage> createState() => _RouletteDemoPageState();
}

class _RouletteDemoPageState extends State<RouletteDemoPage> {
  final _controller = RouletteController<Reward>();
  final _random = math.Random();

  bool _enabled = true;
  bool _isLoading = false;
  bool _useHeart = true;
  String _message = 'Tap START';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 가짜 서버: 0.3~2.5초 뒤 응답. 10% 실패(null), 10% 목록에 없는 보상
  Future<Reward?> _requestReward() async {
    await Future<void>.delayed(Duration(milliseconds: 300 + _random.nextInt(2200)));
    final roll = _random.nextDouble();
    if (roll < 0.1) return null;
    if (roll < 0.2) return const Reward('Mystery', 999);
    return _rewards[_random.nextInt(_rewards.length)];
  }

  void _onCompleted(RouletteOutcome<Reward> outcome) {
    setState(() {
      _message = switch (outcome) {
        RouletteLanded(:final result, :final index) => 'Landed on #$index: ${result.name} ${result.amount}',
        RouletteUnmatched(:final result) => 'Not on the wheel: ${result.name} ${result.amount}',
        RouletteFailed() => 'Failed → stopped on a boundary',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final labelColor = _useHeart ? const Color(0xFF7A1F45) : const Color(0xFFFFFFFF);

    return Scaffold(
      appBar: AppBar(title: const Text('flutter_roulette')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            RouletteWheel<Reward>(
              controller: _controller,
              items: _rewards,
              itemBuilder: (context, reward, slot) => RewardLabel(reward: reward, scale: slot.scale, color: labelColor),
              onSpinRequested: _requestReward,
              onCompleted: _onCompleted,
              onTapDisabled: () => setState(() => _message = 'Disabled'),
              onError: (error, _) => setState(() => _message = 'Error: $error'),
              enabled: _enabled,
              isLoading: _isLoading,
              slotPainter: _useHeart ? const HeartPetalSlotPainter() : const SectorSlotPainter(),
            ),
            const SizedBox(height: 24),
            Text(_message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => FilledButton(
                onPressed: _controller.isSpinning ? null : () => _controller.spin(),
                child: const Text('Spin from outside (controller)'),
              ),
            ),
            SwitchListTile(
              title: const Text('Enabled'),
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
            SwitchListTile(
              title: const Text('Loading'),
              value: _isLoading,
              onChanged: (value) => setState(() => _isLoading = value),
            ),
            SwitchListTile(
              title: const Text('Heart petals'),
              value: _useHeart,
              onChanged: (value) => setState(() => _useHeart = value),
            ),
          ],
        ),
      ),
    );
  }
}

/// 칸 안의 보상 이름 + 수량
class RewardLabel extends StatelessWidget {
  const RewardLabel({super.key, required this.reward, required this.scale, required this.color});

  final Reward reward;
  final double scale;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          reward.name,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
        ),
        Text(
          '${reward.amount}',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}
