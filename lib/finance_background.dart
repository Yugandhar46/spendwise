import 'package:flutter/material.dart';

// =====================================================================
// 1) Home screen background: soft green money icons
// =====================================================================
class PatternBackground extends StatelessWidget {
  final Widget child;
  final Color baseColor;
  final Color iconColor;

  const PatternBackground({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFFF3F9F3),
    this.iconColor = const Color(0xFF2E7D32),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: baseColor,
      child: CustomPaint(
        painter: _FinancePatternPainter(iconColor.withValues(alpha: 0.13)),
        child: child,
      ),
    );
  }
}

// =====================================================================
// 2) Login / Sign up background: indigo gradient + golden rupee coins
// =====================================================================
class MoneyBackdrop extends StatelessWidget {
  final Widget child;

  // 0 = login layout, 1 = sign-up layout
  final int variant;

  const MoneyBackdrop({super.key, required this.child, this.variant = 0});

  @override
  Widget build(BuildContext context) {
    final coins = variant == 0 ? _loginCoins : _signUpCoins;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Deep indigo gradient
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3949AB), Color(0xFF1A237E), Color(0xFF0D1445)],
            ),
          ),
        ),

        // Faint white money icons
        Positioned.fill(
          child: CustomPaint(
            painter: _FinancePatternPainter(
              Colors.white.withValues(alpha: 0.07),
            ),
          ),
        ),

        // Golden coins (they fade when you switch between login and sign up)
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 600),
            child: Stack(
              key: ValueKey(variant),
              fit: StackFit.expand,
              children: [for (final coin in coins) coin.build()],
            ),
          ),
        ),

        // The login card sits on top
        child,
      ],
    );
  }
}

// Where each coin goes: x and y go from -1 (left/top) to 1 (right/bottom)
class _CoinSpec {
  final double x;
  final double y;
  final double size;
  final double angle;
  final double opacity;

  const _CoinSpec(this.x, this.y, this.size, this.angle, this.opacity);

  Widget build() {
    return Align(
      alignment: Alignment(x, y),
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(angle: angle, child: _Coin(size)),
      ),
    );
  }
}

const List<_CoinSpec> _loginCoins = [
  _CoinSpec(-0.92, -0.88, 72, 0.30, 0.95),
  _CoinSpec(0.95, -0.62, 46, -0.40, 0.80),
  _CoinSpec(-0.95, 0.20, 38, 0.50, 0.70),
  _CoinSpec(0.88, 0.78, 86, -0.20, 0.95),
  _CoinSpec(-0.55, 0.96, 52, 0.60, 0.85),
  _CoinSpec(0.15, -0.96, 34, 0.20, 0.60),
];

const List<_CoinSpec> _signUpCoins = [
  _CoinSpec(0.92, -0.90, 78, -0.30, 0.95),
  _CoinSpec(-0.95, -0.55, 44, 0.45, 0.80),
  _CoinSpec(0.96, 0.15, 36, -0.50, 0.70),
  _CoinSpec(-0.88, 0.80, 90, 0.25, 0.95),
  _CoinSpec(0.55, 0.96, 50, -0.60, 0.85),
  _CoinSpec(-0.20, -0.97, 32, -0.20, 0.60),
];

// One golden coin with a rupee sign
class _Coin extends StatelessWidget {
  final double size;

  const _Coin(this.size);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFFFE082), Color(0xFFFFB300)],
        ),
        border: Border.all(color: const Color(0xFFFFF8E1), width: size * 0.06),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          '₹',
          style: TextStyle(
            fontSize: size * 0.55,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF8D6E00),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// The icon pattern painter (shared by both backgrounds)
// =====================================================================
class _FinancePatternPainter extends CustomPainter {
  final Color color;

  _FinancePatternPainter(this.color);

  static const List<IconData> _icons = [
    Icons.savings_outlined,
    Icons.account_balance_outlined,
    Icons.account_balance_wallet_outlined,
    Icons.currency_rupee,
    Icons.credit_card_outlined,
    Icons.receipt_long_outlined,
    Icons.calculate_outlined,
    Icons.lock_outline,
    Icons.payments_outlined,
    Icons.monetization_on_outlined,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const double cell = 80; // space between icons
    int row = 0;

    for (double y = 0; y < size.height + cell; y += cell) {
      // Every second row is shifted sideways, like bricks
      final double startX = row.isEven ? 0 : cell / 2;
      int col = 0;

      for (double x = startX; x < size.width + cell; x += cell) {
        final icon = _icons[(row * 3 + col) % _icons.length];
        final double angle = (((row + col) % 5) - 2) * 0.15; // slight tilt
        _drawIcon(canvas, icon, Offset(x, y), angle);
        col++;
      }
      row++;
    }
  }

  void _drawIcon(Canvas canvas, IconData icon, Offset center, double angle) {
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: 30,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FinancePatternPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
