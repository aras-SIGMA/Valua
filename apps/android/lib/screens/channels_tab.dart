import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:valua_hpp_core/hpp.dart';

import '../models/product.dart';
import '../theme.dart';
import '../widgets/app_ui.dart';

class ChannelsTab extends StatelessWidget {
  final Product product;
  final HppResult? result;
  final String? error;
  final ValueChanged<ChannelConfig> onEditChannel;

  const ChannelsTab({
    super.key,
    required this.product,
    required this.result,
    required this.error,
    required this.onEditChannel,
  });

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          Text('Harga per kanal', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 6),
          Text(product.name, style: const TextStyle(color: ValuaTheme.muted, fontSize: 14)),
          const SizedBox(height: ValuaTheme.sectionGap),
          _headlineCard(),
          const SizedBox(height: ValuaTheme.gap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Perbandingan kanal'),
                const SizedBox(height: 6),
                const Text(
                  'Ketuk kanal untuk mengubah komisi dan biaya tetap sesuai tarif tokomu.',
                  style: TextStyle(color: ValuaTheme.muted, fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 12),
                for (final channel in product.channels) _channelRow(channel),
              ],
            ),
          ),
          const SizedBox(height: ValuaTheme.gap),
          OutlinedButton.icon(
            onPressed: result == null ? null : () => _copySummary(context),
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('Salin ringkasan'),
          ),
        ],
      );

  Widget _headlineCard() {
    final warnings = result?.channels.where((c) => c.warning).length ?? 0;
    final danger = error != null || warnings > 0;
    return AppCard(
      borderColor: danger ? ValuaTheme.danger.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel('HPP per ${product.outputUnit}'),
          Text(
            result == null ? '—' : ValuaTheme.rupiahDesimal(result!.hppPerUnit),
            style: const TextStyle(color: ValuaTheme.ink, fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: -0.04),
          ),
          const SizedBox(height: 4),
          Text(
            'Target bersih ${ValuaTheme.rupiah(product.targetNet)} · total batch ${result == null ? '—' : ValuaTheme.rupiah(result!.totals.batch)}',
            style: const TextStyle(color: ValuaTheme.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (error != null)
            Text(error!, style: const TextStyle(color: ValuaTheme.danger, fontSize: 13, height: 1.4))
          else if (warnings > 0)
            Text(
              '$warnings kanal punya uang bersih di bawah HPP + 15%. Naikkan target atau cek komisi.',
              style: const TextStyle(color: ValuaTheme.danger, fontSize: 13, height: 1.4),
            )
          else
            const Text('Margin aman di semua kanal ✓', style: TextStyle(color: ValuaTheme.greenDeep, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _channelRow(ChannelConfig channel) {
    final res = result?.channels.where((c) => c.id == channel.id).firstOrNull;
    final warning = res?.warning ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: warning ? ValuaTheme.warningSoft : (res != null && res.price > 0 ? ValuaTheme.greenSoft : ValuaTheme.inset),
        borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
        child: ListTile(
          onTap: () => onEditChannel(channel),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ValuaTheme.radiusControl),
            side: BorderSide(color: warning ? ValuaTheme.danger.withValues(alpha: 0.45) : ValuaTheme.insetBorder),
          ),
          title: Text(
            channel.label,
            style: TextStyle(
              color: warning ? ValuaTheme.danger : ValuaTheme.ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            '${(channel.commissionRate * 100).toStringAsFixed(0)}% + ${ValuaTheme.rupiah(channel.fixedFee)}'
            '${res == null ? '' : ' · bersih ${ValuaTheme.rupiah(res.netReceived)}'}'
            '${warning ? ' · peringatan margin' : ''}',
            style: TextStyle(color: warning ? ValuaTheme.danger : ValuaTheme.muted, fontSize: 12),
          ),
          trailing: Text(
            res == null ? '—' : ValuaTheme.rupiah(res.price.toDouble()),
            style: TextStyle(
              color: warning ? ValuaTheme.danger : ValuaTheme.greenDeep,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _copySummary(BuildContext context) async {
    final buffer = StringBuffer()
      ..writeln('Valua · ${product.name}')
      ..writeln('HPP per ${product.outputUnit}: ${ValuaTheme.rupiahDesimal(result!.hppPerUnit)}')
      ..writeln('Total batch: ${ValuaTheme.rupiah(result!.totals.batch)}')
      ..writeln('Target bersih: ${ValuaTheme.rupiah(product.targetNet)}')
      ..writeln('Harga jual per kanal:');
    for (final ch in result!.channels) {
      final label = product.channels.firstWhere((c) => c.id == ch.id).label;
      buffer.writeln('• $label: ${ValuaTheme.rupiah(ch.price.toDouble())}'
          ' (bersih ${ValuaTheme.rupiah(ch.netReceived)}${ch.warning ? ' · PERINGATAN MARGIN' : ''})');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ringkasan disalin.')));
    }
  }
}
