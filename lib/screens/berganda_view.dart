import 'package:flutter/material.dart';

import '../services/arcgis_service.dart';
import '../services/auth_service.dart';
import '../services/berganda_service.dart';
import '../services/draft_service.dart';
import '../theme.dart';
import '../widgets/sub_chip.dart';

/// Lot berganda in Cari & Kemaskini (10-Nov-2026): groups of records that
/// look like one lot entered more than once. The officer picks the one to
/// keep; SmartMap keeps the choice for HQ, who remove the others in ArcGIS.
///
/// Two tabs: "Pasti" (same owner, lot and mukim) and "Mungkin" (same lot
/// number, another owner). [searchTick] changes whenever the search button
/// is pressed, so the list reloads with the boxes' current values.
class BergandaView extends StatefulWidget {
  final String name;
  final String mukim;
  final String lot;
  final int searchTick;

  /// Reports how many sure (Pasti) groups there are, for the main tab.
  final ValueChanged<int> onPastiCount;

  const BergandaView({
    super.key,
    required this.name,
    required this.mukim,
    required this.lot,
    required this.searchTick,
    required this.onPastiCount,
  });

  @override
  State<BergandaView> createState() => _BergandaViewState();
}

class _BergandaViewState extends State<BergandaView> {
  JenisBerganda _jenis = JenisBerganda.pasti;
  List<LotGroup>? _groups;
  int _total = 0;

  /// How many groups each tab had when last loaded, for its chip.
  final Map<JenisBerganda, int> _counts = {};
  String? _error;
  bool _loading = false;

  /// True while the groups shown are examples (SmartMap has no Lot berganda yet).
  bool _contoh = false;

  /// Each load gets a number, so an older answer arriving late is ignored.
  int _load = 0;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(BergandaView old) {
    super.didUpdateWidget(old);
    if (old.searchTick != widget.searchTick) _fetch();
  }

  /// Tells the main tab after this frame: the first load starts while
  /// building.
  void _report() {
    if (_jenis != JenisBerganda.pasti || _groups == null) return;
    final n = _groups!.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onPastiCount(n);
    });
  }

  Future<void> _fetch() async {
    final load = ++_load;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await BergandaService.fetch(
        _jenis,
        name: widget.name,
        mukim: widget.mukim,
        lot: widget.lot,
      );
      if (!mounted || load != _load) return;
      setState(() {
        _contoh = false;
        _groups = r.groups;
        _total = r.total;
        _counts[_jenis] = r.groups.length;
      });
      _report();
    } catch (e) {
      if (!mounted || load != _load) return;
      if (BergandaService.routeMissing(e)) {
        final g = BergandaService.contoh(_jenis);
        setState(() {
          _contoh = true;
          _groups = g;
          _total = g.length;
          _counts[_jenis] = g.length;
        });
        return;
      }
      setState(() {
        _groups = null;
        _error = DraftService.isNetworkError(e)
            ? 'Tiada sambungan internet. Lot berganda perlu dibuka dalam talian.'
            : DraftService.describeError(e);
      });
    } finally {
      if (mounted && load == _load) setState(() => _loading = false);
    }
  }

  void _setJenis(JenisBerganda j) {
    if (j == _jenis) return;
    setState(() {
      _jenis = j;
      _groups = null;
    });
    _fetch();
  }

  Future<void> _open(LotGroup group) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _ChooseDialog(group: group),
    );
    if (sent != true || !mounted) return;
    setState(() {
      _groups = [
        for (final g in _groups ?? <LotGroup>[])
          if (g.kunci != group.kunci) g,
      ];
      _total = _total > 0 ? _total - 1 : 0;
      _counts[_jenis] = _groups!.length;
    });
    _report();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Pilihan dihantar. Rekod lain menunggu semakan HQ.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final desktop = isDesktop(context);
    final tabs = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          for (final (i, j) in JenisBerganda.values.indexed)
            Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
              child: SubChip(
                label: j.label,
                icon: j == JenisBerganda.pasti
                    ? Icons.content_copy
                    : Icons.help_outline,
                count: _counts[j],
                showCount: j == _jenis,
                selected: j == _jenis,
                onTap: () => _setJenis(j),
              ),
            ),
        ],
      ),
    );
    final hint = Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        _groups == null
            ? _jenis.hint
            : _total > (_groups?.length ?? 0)
            ? '${_jenis.hint} · ${fmtInt(_total)} kumpulan, '
                  'menunjukkan ${_groups!.length}'
            : '${_jenis.hint} · ${fmtInt(_groups!.length)} kumpulan',
        style: theme.textTheme.bodySmall?.copyWith(color: smartMuted),
      ),
    );

    Widget body;
    if (_loading) {
      body = const Padding(
        padding: EdgeInsets.only(top: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (_error != null) {
      body = _Empty(
        icon: Icons.cloud_off,
        text: 'Gagal memuatkan lot berganda:\n$_error',
        onRetry: _fetch,
      );
    } else if (_groups?.isEmpty ?? false) {
      body = const _Empty(
        icon: Icons.task_alt,
        text: 'Tiada lot berganda untuk carian ini',
      );
    } else {
      body = Column(
        children: [
          for (final g in _groups ?? <LotGroup>[])
            _GroupCard(group: g, onTap: () => _open(g)),
        ],
      );
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tabs,
        if (_contoh && !_loading)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: smartGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Contoh sahaja. Data sebenar akan muncul selepas SmartMap dikemas kini.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        hint,
        body,
      ],
    );
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: desktop
            ? const EdgeInsets.fromLTRB(32, 20, 32, 32)
            : const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [desktop ? desktopContent(content) : content],
      ),
    );
  }
}

/// One group in the list: the lot, where it is, and how many records.
class _GroupCard extends StatelessWidget {
  final LotGroup group;
  final VoidCallback onTap;

  const _GroupCard({required this.group, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = {for (final r in group.rekod) r.nama}.toList();
    final pasti = group.jenis == JenisBerganda.pasti;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (pasti ? smartOrange : smartGold).withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${group.rekod.length}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: pasti ? smartOrange : smartGoldDeep,
                        height: 1,
                      ),
                    ),
                    Text(
                      'rekod',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9,
                        color: pasti ? smartOrange : smartGoldDeep,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lot ${group.noLot}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${group.mukim} · ${group.daerah}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: smartMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      names.length == 1
                          ? names.first
                          : '${names.first} + ${names.length - 1} pemilik lain',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 20, color: smartMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// The records of one group side by side; the officer picks the one to keep
/// and sends it for HQ's review. Pops true once sent.
class _ChooseDialog extends StatefulWidget {
  final LotGroup group;

  const _ChooseDialog({required this.group});

  @override
  State<_ChooseDialog> createState() => _ChooseDialogState();
}

class _ChooseDialogState extends State<_ChooseDialog> {
  static const _dialogBg = Color(0xFFFFFDF9);

  final _catatan = TextEditingController();
  String? _keep;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final keep = widget.group.rekod.firstWhere((r) => r.globalId == _keep);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await BergandaService.submit(widget.group, keep, catatan: _catatan.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = DraftService.isNetworkError(e)
            ? 'Tiada sambungan internet. Sila cuba lagi apabila dalam talian.'
            : DraftService.describeError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final group = widget.group;
    final canEdit = AuthService.user.value?.canEdit != false;
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          fillColor: Colors.white,
        ),
      ),
      child: Dialog(
        backgroundColor: _dialogBg,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.jenis.label.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: group.jenis == JenisBerganda.pasti
                                  ? smartOrange
                                  : smartGoldDeep,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Lot ${group.noLot}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${group.mukim} · ${group.daerah} · '
                            '${group.negeri}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: smartMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Tutup',
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _sending ? null : () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final (i, r) in group.rekod.indexed)
                  _RecordOption(
                    index: i + 1,
                    lot: r,
                    selected: _keep == r.globalId,
                    marked: _keep != null && _keep != r.globalId,
                    onTap: _sending
                        ? null
                        : () => setState(() => _keep = r.globalId),
                  ),
                const SizedBox(height: 6),
                TextField(
                  controller: _catatan,
                  enabled: !_sending,
                  maxLength: 500,
                  maxLines: 2,
                  minLines: 1,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (pilihan)',
                    hintText: 'cth. rekod kedua ialah salinan',
                  ),
                ),
                if (_error case final e?) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 18,
                        color: smartOrange,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          e,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: smartOrange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (!canEdit) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Anda hanya boleh melihat. Pilihan perlu dibuat oleh '
                    'pegawai yang mempunyai akses Edit PPSKG.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: smartMuted,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: smartGold,
                      foregroundColor: smartInk,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _keep == null || _sending || !canEdit
                        ? null
                        : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send, size: 18),
                    label: Text(
                      _sending ? 'Menghantar…' : 'Hantar untuk semakan HQ',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One record in the choice: its details, and whether it is kept or goes.
class _RecordOption extends StatelessWidget {
  final int index;
  final LotRecord lot;
  final bool selected;

  /// Another record was chosen, so this one goes to HQ for removal.
  final bool marked;
  final VoidCallback? onTap;

  const _RecordOption({
    required this.index,
    required this.lot,
    required this.selected,
    required this.marked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = selected
        ? smartGreen
        : marked
        ? smartOrange.withValues(alpha: 0.5)
        : theme.colorScheme.outlineVariant;
    Widget line(String label, String? value) => Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: smartMuted),
            ),
          ),
          Expanded(
            child: Text(
              value == null || value.isEmpty ? '-' : value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected
              ? smartGreen.withValues(alpha: 0.07)
              : marked
              ? smartOrange.withValues(alpha: 0.04)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: selected ? smartGreen : smartMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Rekod $index · ${lot.nama}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (selected || marked)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (selected ? smartGreen : smartOrange)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          selected ? 'Simpan' : 'Untuk dipadam',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: selected ? smartGreen : smartOrange,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 28),
                  child: Column(
                    children: [
                      if (lot.nokp.isNotEmpty)
                        line('No. KP', lot.formattedNokp),
                      line('Luas', '${lot.luas.toStringAsFixed(4)} ha'),
                      line('Status torehan', lot.statusTorehan),
                      line(
                        'Tahun tanam',
                        lot.tahunTanam == null || lot.tahunTanam == 0
                            ? null
                            : '${lot.tahunTanam}',
                      ),
                      line('Pegawai', lot.namaPengawai),
                      line('Sumber', lot.statusTorehanSource),
                      line('ID lot', lot.lotId),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  const _Empty({required this.icon, required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: smartMuted),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Cuba lagi')),
          ],
        ],
      ),
    );
  }
}
