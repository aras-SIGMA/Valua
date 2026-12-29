import 'package:flutter/material.dart';

import '../theme.dart';

class BrandHeading extends StatelessWidget {
  final String title;
  const BrandHeading(this.title, {super.key});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Image.asset('assets/brand/logo-mark.png', width: 22, height: 22, filterQuality: FilterQuality.medium),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.02,
                  ),
            ),
          ),
        ],
      );
}

class AppCard extends StatelessWidget {
  final Widget child;
  final Color? borderColor;
  final double? width;
  final EdgeInsetsGeometry padding;

  const AppCard({
    super.key,
    required this.child,
    this.borderColor,
    this.width,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: padding,
        decoration: ValuaTheme.cardDecoration(borderColor: borderColor),
        child: child,
      );
}

class FieldLabel extends StatelessWidget {
  final String text;
  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(color: ValuaTheme.greenDeep, fontSize: 12, fontWeight: FontWeight.w700),
        ),
      );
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
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: ValuaTheme.greenSoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$step',
              style: const TextStyle(color: ValuaTheme.greenDeep, fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: ValuaTheme.ink, fontSize: 17, fontWeight: FontWeight.w800, height: 1.25),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: ValuaTheme.ink, fontSize: 17, fontWeight: FontWeight.w800, height: 1.25),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      );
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
  Widget build(BuildContext context) => Container(
        height: 46,
        decoration: BoxDecoration(
          color: ValuaTheme.inset,
          borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
          border: Border.all(color: ValuaTheme.insetBorder),
        ),
        child: Row(
          children: [
            _stepButton(Icons.remove, 'Kurangi', () => _change(-step)),
            Expanded(
              child: TextFormField(
                key: fieldKey,
                initialValue: _label,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: ValuaTheme.ink, fontSize: 16, fontWeight: FontWeight.w800),
                decoration: const InputDecoration(isDense: true, border: InputBorder.none, contentPadding: EdgeInsets.zero),
                onChanged: (v) => onChanged(double.tryParse(v.replaceAll(',', '.')) ?? 0),
              ),
            ),
            _stepButton(Icons.add, 'Tambah', () => _change(step)),
          ],
        ),
      );

  Widget _stepButton(IconData icon, String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 18, color: ValuaTheme.green),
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
    final choices = items.contains(value) ? items : [value, ...items];
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: value,
      icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: ValuaTheme.muted),
      decoration: const InputDecoration(),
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
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label),
          TextFormField(
            key: fieldKey,
            initialValue: value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString(),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(),
            onChanged: (v) => onChanged(double.tryParse(v.replaceAll(',', '.')) ?? 0),
          ),
        ],
      );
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
