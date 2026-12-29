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
  final bool marketMode;
  final MarketPriceResult? marketResult;
  final String? marketError;
  final ValueChanged<bool> onToggleMarketMode;
  final ValueChanged<double> onMarketPriceChanged;
  final ValueChanged<ChannelConfig> onEditChannel;

  const ChannelsTab({
    super.key,
    required this.product,
    required this.result,
    required this.error,
    required this.marketMode,
    required this.marketResult,
    required this.marketError,
    required this.onToggleMarketMode,
    required this.onMarketPriceChanged,
    required this.onEditChannel,
  });

  @override
  Widget build(BuildContext context) {
    final c = ValuaColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const BrandHeading('Harga per kanal'),
        const SizedBox(height: ValuaTheme.spaceSm),
        Text(product.name, style: TextStyle(color: c.muted, fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: ValuaTheme.gap),
        _headlineCard(c),
        const SizedBox(height: ValuaTheme.gap),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Perbandingan kanal'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      key: const Key('mode-target'),
                      label: const Text('Target untung'),
                      selected: !marketMode,
                      onSelected: (_) => onToggleMarketMode(false),
                      selectedColor: c.greenSoft,
                      side: BorderSide(color: !marketMode ? c.green : c.insetBorder),
                      backgroundColor: c.inset,
                      labelStyle: TextStyle(
                        fontFamily: 'Manrope',
                        color: !marketMode ? c.greenDeep : c.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      key: const Key('mode-market'),
                      label: const Text('Cek harga pasar'),
                      selected: marketMode,
                      onSelected: (_) => onToggleMarketMode(true),
                      selectedColor: c.greenSoft,
                      side: BorderSide(color: marketMode ? c.green : c.insetBorder),
                      backgroundColor: c.inset,
                      labelStyle: TextStyle(
                        fontFamily: 'Manrope',
                        color: marketMode ? c.greenDeep : c.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (marketMode) ...[
                const SizedBox(height: 12),
                NumberField(
                  fieldKey: const Key('market-price'),
                  label: 'Harga jual pasar / kompetitor (Rp)',
                  value: product.marketPrice,
                  onChanged: onMarketPriceChanged,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                marketMode
                    ? 'Angka utama menunjukkan uang bersih diterima setelah potongan. Ketuk kanal untuk ubah tarif.'
                    : 'Ketuk kanal untuk mengubah komisi dan biaya tetap sesuai tarif tokomu.',
                style: TextStyle(color: c.muted, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 12),
              if (marketMode && marketError != null)
                Text(marketError!, style: TextStyle(color: c.danger, fontSize: 13, fontWeight: FontWeight.w600))
              else
                _channelGrid(c),
            ],
          ),
        ),
        const SizedBox(height: ValuaTheme.gap),
        OutlinedButton.icon(
          onPressed: (marketMode ? marketResult == null : result == null)
              ? null
              : () => _copySummary(context),
          icon: const Icon(Icons.copy_outlined, size: 18),
          label: const Text('Salin ringkasan'),
        ),
      ],
    );
  }

  Widget _headlineCard(ValuaColors c) {
    final warnings = result?.channels.where((ch) => ch.warning).length ?? 0;
    final danger = error != null || warnings > 0;
    return AppCard(
      highlight: true,
      borderColor: danger ? c.danger.withValues(alpha: 0.55) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel('HPP per ${product.outputUnit}'),
          Text(
            result == null ? '—' : ValuaTheme.rupiahDesimal(result!.hppPerUnit),
            style: TextStyle(
              color: c.ink,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.04,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Target bersih ${ValuaTheme.rupiah(product.targetNet)} · total batch ${result == null ? '—' : ValuaTheme.rupiah(result!.totals.batch)}',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (error != null)
            Text(error!, style: TextStyle(color: c.danger, fontSize: 13, height: 1.4, fontWeight: FontWeight.w600))
          else if (warnings > 0)
            Text(
              '$warnings kanal punya uang bersih di bawah HPP + 15%. Naikkan target atau cek komisi.',
              style: TextStyle(color: c.danger, fontSize: 13, height: 1.4, fontWeight: FontWeight.w600),
            )
          else
            Text('Margin aman di semua kanal ✓',
                style: TextStyle(color: c.greenDeep, fontSize: 13, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _channelGrid(ValuaColors c) {
    final channels = product.channels;
    return Column(
      children: [
        for (var i = 0; i < channels.length; i += 2) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _channelCell(c, channels[i])),
                const SizedBox(width: ValuaTheme.spaceSm),
                Expanded(
                  child: i + 1 < channels.length
                      ? _channelCell(c, channels[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          if (i + 2 < channels.length) const SizedBox(height: ValuaTheme.spaceSm),
        ],
      ],
    );
  }

  Widget _channelCell(ValuaColors c, ChannelConfig channel) {
    final targetRes = marketMode ? null : result?.channels.where((ch) => ch.id == channel.id).firstOrNull;
    final marketRes = marketMode ? marketResult?.channels.where((ch) => ch.id == channel.id).firstOrNull : null;
    final warning = marketMode ? (marketRes?.warning ?? false) : (targetRes?.warning ?? false);
    final hasValue = marketMode ? marketRes != null : (targetRes != null && targetRes.price > 0);
    final primaryValue = marketMode
        ? (marketRes == null ? '—' : ValuaTheme.rupiah(marketRes.netReceived))
        : (targetRes == null ? '—' : ValuaTheme.rupiah(targetRes.price.toDouble()));
    final metaLine = '${(channel.commissionRate * 100).toStringAsFixed(0)}% + ${ValuaTheme.rupiah(channel.fixedFee)}';
    final detailLine = marketMode
        ? (marketRes == null
            ? ''
            : 'Untung ${ValuaTheme.rupiah(marketRes.profit)} (${marketRes.marginPercent.toStringAsFixed(1).replaceAll('.', ',')}%)')
        : (targetRes == null ? '' : 'Bersih ${ValuaTheme.rupiah(targetRes.netReceived)}');

    return Material(
      color: warning ? c.warningSoft : (hasValue ? c.greenSoft : c.inset),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => onEditChannel(channel),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: warning ? c.danger.withValues(alpha: 0.45) : c.insetBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: warning ? c.danger : c.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metaLine,
                    style: TextStyle(color: warning ? c.danger : c.muted, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    primaryValue,
                    style: TextStyle(
                      color: warning ? c.danger : c.greenDeep,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (detailLine.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      detailLine,
                      style: TextStyle(color: warning ? c.danger : c.muted, fontSize: 11),
                    ),
                  ],
                  if (warning) ...[
                    const SizedBox(height: 4),
                    Text(
                      'peringatan margin',
                      style: TextStyle(color: c.danger, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copySummary(BuildContext context) async {
    final buffer = StringBuffer();
    if (marketMode && marketResult != null) {
      buffer
        ..writeln('Valua · ${product.name} (Cek Harga Pasar)')
        ..writeln('HPP per ${product.outputUnit}: ${ValuaTheme.rupiahDesimal(marketResult!.hppPerUnit)}')
        ..writeln('Harga jual pasar: ${ValuaTheme.rupiah(marketResult!.sellingPrice)}')
        ..writeln('Hasil bersih & margin per kanal:');
      for (final ch in marketResult!.channels) {
        final label = product.channels.firstWhere((item) => item.id == ch.id).label;
        buffer.writeln('• $label: bersih ${ValuaTheme.rupiah(ch.netReceived)}'
            ' · untung ${ValuaTheme.rupiah(ch.profit)}'
            ' (${ch.marginPercent.toStringAsFixed(1).replaceAll('.', ',')}%${ch.warning ? ' · PERINGATAN MARGIN' : ''})');
      }
    } else if (result != null) {
      buffer
        ..writeln('Valua · ${product.name}')
        ..writeln('HPP per ${product.outputUnit}: ${ValuaTheme.rupiahDesimal(result!.hppPerUnit)}')
        ..writeln('Total batch: ${ValuaTheme.rupiah(result!.totals.batch)}')
        ..writeln('Target bersih: ${ValuaTheme.rupiah(product.targetNet)}')
        ..writeln('Harga jual per kanal:');
      for (final ch in result!.channels) {
        final label = product.channels.firstWhere((item) => item.id == ch.id).label;
        buffer.writeln('• $label: ${ValuaTheme.rupiah(ch.price.toDouble())}'
            ' (bersih ${ValuaTheme.rupiah(ch.netReceived)}${ch.warning ? ' · PERINGATAN MARGIN' : ''})');
      }
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ringkasan disalin.')));
    }
  }
}
