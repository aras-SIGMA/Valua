import 'dart:ui';

import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';

class ValuaBackdrop extends StatelessWidget {
  final Widget child;
  const ValuaBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.canvasTop, c.canvasBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: Align(
              alignment: const Alignment(-0.85, -0.9),
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [c.orbPrimary, c.orbPrimary.withValues(alpha: 0)]),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Align(
              alignment: const Alignment(0.9, -0.55),
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [c.orbSecondary, c.orbSecondary.withValues(alpha: 0)]),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class BrandHeading extends StatelessWidget {
  final String title;
  const BrandHeading(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    final scope = ValuaThemeScope.maybeOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Image.asset('assets/brand/logo-mark.png', width: 22, height: 22, filterQuality: FilterQuality.medium),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        if (scope != null)
          Builder(
            builder: (btnContext) => Material(
              color: c.card,
              shape: CircleBorder(side: BorderSide(color: c.insetBorder)),
              child: IconButton(
                key: ValueKey('theme-toggle-$title'),
                tooltip: isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  final box = btnContext.findRenderObject() as RenderBox?;
                  final origin = box != null && box.hasSize
                      ? box.localToGlobal(box.size.center(Offset.zero))
                      : null;
                  scope.onToggleTheme(origin);
                },
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 330),
                  transitionBuilder: (child, animation) {
                    final isSun = child.key == const ValueKey('sun-icon');
                    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
                    final turns = Tween<double>(
                      begin: isSun ? (25 / 360) : (-25 / 360),
                      end: 0,
                    ).animate(curved);
                    final scale = Tween<double>(begin: 0.55, end: 1.0).animate(curved);
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: scale,
                        child: RotationTransition(
                          turns: turns,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: Icon(
                    isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    key: ValueKey(isDark ? 'sun-icon' : 'moon-icon'),
                    size: 18,
                    color: c.greenDeep,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final Color? borderColor;
  final double? width;
  final EdgeInsetsGeometry padding;
  final bool highlight;
  final bool frosted;

  const AppCard({
    super.key,
    required this.child,
    this.borderColor,
    this.width,
    this.padding = const EdgeInsets.all(20),
    this.highlight = false,
    this.frosted = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    final radius = BorderRadius.circular(ValuaTheme.radiusCard);
    final box = Container(
      width: width,
      padding: padding,
      decoration: BoxDecoration(
        color: highlight ? null : c.card,
        gradient: highlight
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.heroStart, c.heroEnd],
              )
            : null,
        borderRadius: radius,
        border: Border.all(color: borderColor ?? c.cardBorder, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: c.cardShadow,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );

    if (!frosted && !highlight) return box;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: box,
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(color: c.greenDeep, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class StepHeader extends StatelessWidget {
  final int step;
  final String title;
  final Widget? trailing;

  const StepHeader({
    super.key,
    required this.step,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.greenSoft,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$step',
            style: TextStyle(color: c.greenDeep, fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(color: c.ink, fontSize: 17, fontWeight: FontWeight.w800, height: 1.25),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(color: c.ink, fontSize: 17, fontWeight: FontWeight.w800, height: 1.25),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class QuantityStepper extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final double step;
  final double min;
  final Key? fieldKey;

  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min = 0,
    this.fieldKey,
  });

  void _change(double delta) {
    final next = (value + delta) * 1000;
    final rounded = (next.round() / 1000).clamp(min, double.infinity);
    onChanged(rounded);
  }

  String get _label => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: c.inset,
        borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
        border: Border.all(color: c.insetBorder),
      ),
      child: Row(
        children: [
          _stepButton(c, Icons.remove, 'Kurangi', () => _change(-step)),
          Expanded(
            child: TextFormField(
              key: fieldKey,
              initialValue: _label,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(
                color: c.ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: const InputDecoration(
                filled: false,
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (v) => onChanged(double.tryParse(v.replaceAll(',', '.')) ?? 0),
            ),
          ),
          _stepButton(c, Icons.add, 'Tambah', () => _change(step)),
        ],
      ),
    );
  }

  Widget _stepButton(ValuaColors c, IconData icon, String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 18, color: c.greenDeep),
          ),
        ),
      );
}

class UnitDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const UnitDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    final choices = items.contains(value) ? items : [value, ...items];
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: value,
      dropdownColor: c.cardSolid,
      icon: Icon(Icons.keyboard_arrow_down, size: 18, color: c.muted),
      decoration: const InputDecoration(),
      style: TextStyle(fontFamily: 'Manrope', color: c.ink, fontSize: 14, fontWeight: FontWeight.w600),
      items: choices
          .map((u) => DropdownMenuItem(value: u, child: Text(u, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class NumberField extends StatelessWidget {
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final Key? fieldKey;

  const NumberField({
    super.key,
    this.fieldKey,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        TextFormField(
          key: fieldKey,
          initialValue: value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(
            color: c.ink,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: const InputDecoration(),
          onChanged: (v) => onChanged(double.tryParse(v.replaceAll(',', '.')) ?? 0),
        ),
      ],
    );
  }
}

class GreenPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  const GreenPillButton(this.label, {super.key, this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon ?? Icons.calculate_outlined, size: 20),
        label: Text(label),
      );
}
