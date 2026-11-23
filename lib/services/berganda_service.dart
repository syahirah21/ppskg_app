import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'arcgis_service.dart';
import 'auth_service.dart';
import 'embed.dart';
import 'smartmap_api.dart';

/// The two kinds of Lot berganda.
enum JenisBerganda {
  /// Same owner, lot number and mukim: almost certainly one lot twice.
  pasti('Pasti berganda', 'Pemilik, no. lot dan mukim sama'),

  /// Same lot number, mukim and district, but another owner.
  mungkin('Mungkin berganda', 'No. lot sama, pemilik berbeza');

  final String label;
  final String hint;

  const JenisBerganda(this.label, this.hint);
}

/// Records in the layer that look like one lot entered more than once.
class LotGroup {
  /// Identifies the group on SmartMap (a hash of its GlobalIDs).
  final String kunci;
  final JenisBerganda jenis;
  final String noLot;
  final String mukim;
  final String daerah;
  final String negeri;
  final List<LotRecord> rekod;

  const LotGroup({
    required this.kunci,
    required this.jenis,
    required this.noLot,
    required this.mukim,
    required this.daerah,
    required this.negeri,
    required this.rekod,
  });

  factory LotGroup.fromJson(Map<String, dynamic> j) => LotGroup(
    kunci: j['kunci'] as String,
    jenis: JenisBerganda.values.byName(j['jenis'] as String),
    noLot: (j['no_lot'] as String?)?.trim() ?? '',
    mukim: (j['mukim'] as String?)?.trim() ?? '',
    daerah: (j['daerah'] as String?)?.trim() ?? '',
    negeri: (j['negeri'] as String?)?.trim() ?? '',
    rekod: [
      for (final r in j['rekod'] as List)
        LotRecord.fromAttributes(r as Map<String, dynamic>),
    ],
  );
}

/// Lot berganda (10-Nov-2026): the groups and the officer's choice of which
/// record to keep. Both go through SmartMap, which checks the group against
/// the layer and keeps the choice for HQ. Nothing is deleted from ArcGIS.
///
/// Inside SmartMap the session is used ([SmartMapApi]); on the phone, the
/// token from signing in ([AuthService.apiHeaders]).
class BergandaService {
  BergandaService._();

  @visibleForTesting
  static http.Client client = http.Client();

  static const _timeout = Duration(seconds: 60);

  /// Example groups (16-Nov-2026), shown while SmartMap has no Lot berganda
  /// yet. Their [LotGroup.kunci] starts with "contoh-"; choosing one sends
  /// nothing.
  static List<LotGroup> contoh(JenisBerganda jenis) {
    LotRecord r(String id, String nama, String nokp, String lot, String status,
            double luas, int? tahun) =>
        LotRecord(
          globalId: 'contoh-$id',
          lotId: 'KG-$id',
          nama: nama,
          nokp: nokp,
          noLot: lot,
          mukim: 'Bertoreh',
          daerah: 'Kulim',
          negeri: 'Kedah',
          luas: luas,
          statusTorehan: status,
          statusTorehanSource: null,
          namaPengawai: null,
          tahunTanam: tahun,
          noPermohonan: null,
        );
    LotGroup g(String k, String lot, List<LotRecord> rekod) => LotGroup(
      kunci: 'contoh-$k',
      jenis: jenis,
      noLot: lot,
      mukim: 'Bertoreh',
      daerah: 'Kulim',
      negeri: 'Kedah',
      rekod: rekod,
    );
    if (jenis == JenisBerganda.pasti) {
      return [
        g('p1', '1204', [
          r('1', 'AHMAD BIN ISMAIL', '650312025511', '1204', 'Bertoreh', 2.1, 2008),
          r('2', 'AHMAD BIN ISMAIL', '650312025511', '1204', 'Belum ditoreh', 2.1, null),
        ]),
        g('p2', '587', [
          r('3', 'SITI AMINAH BINTI HASSAN', '720918025244', '587', 'Bertoreh', 1.4, 2012),
          r('4', 'SITI AMINAH BINTI HASSAN', '720918025244', '587', 'Bertoreh', 1.4, 2012),
          r('5', 'SITI AMINAH BINTI HASSAN', '720918025244', '587', 'Belum ditoreh', 1.4, null),
        ]),
      ];
    }
    return [
      g('m1', '902', [
        r('6', 'LEE KOK WAH', '580204025337', '902', 'Bertoreh', 3.0, 2005),
        r('7', 'ROSLI BIN OMAR', '810630025119', '902', 'Belum ditoreh', 3.0, null),
      ]),
    ];
  }

  /// Whether SmartMap has no such route yet (not deployed).
  static bool routeMissing(Object e) =>
      e.toString().contains('could not be found');

  static Uri _url([Map<String, String> params = const {}]) {
    final uri = Uri.parse('$kSmartMapUrl/api/v1/ppskg/lot/berganda');
    return params.isEmpty ? uri : uri.replace(queryParameters: params);
  }

  /// Fields that make two records "the same lot", for each kind.
  static const _medan = {
    JenisBerganda.pasti: ['NOKP', 'NO_LOT', 'MUKIM_TANAH'],
    JenisBerganda.mungkin: ['NO_LOT', 'MUKIM_TANAH', 'DAERAH'],
  };

  /// Real lot numbers only (not blank, 0, "-", "TIADA" and the like).
  static const _lotSebenar =
      "NO_LOT IS NOT NULL AND NO_LOT <> '' AND NO_LOT NOT IN "
      "('0', '00', '000', '-', '--', '.', 'TIADA', 'N/A', 'NA') "
      "AND NO_LOT NOT LIKE '%/0'";

  static String _lit(String v) => "'${v.replaceAll("'", "''")}'";

  static Future<Map<String, dynamic>> _gis(Map<String, String> params) async {
    const gagal = 'Pelayan GIS RISDA tidak dapat dihubungi. Sila cuba '
        'sebentar lagi.';
    final res = await client
        .post(
          Uri.parse('${ArcGisService.layerUrl}/query'),
          body: {...params, 'f': 'json'},
        )
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception(gagal);
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (body['error'] != null) throw Exception(gagal);
    return body;
  }

  /// Lot berganda straight from Lot_Getah_Satu_Malaysia, as Belum lengkap
  /// reads it (16-Nov-2026): count the repeated combinations first, then
  /// fetch the records of the biggest ones, 20 groups at most.
  static Future<({List<LotGroup> groups, int total})> _fetchGis(
    JenisBerganda jenis,
    String name,
    String mukim,
    String lot,
  ) async {
    final medan = _medan[jenis]!;
    final parts = <String>[];
    final term = name.trim().toUpperCase();
    if (term.isNotEmpty) {
      final padan = [
        'UPPER(NAMA) LIKE ${_lit('%$term%')}',
        'UPPER(no_permohonan_esrm) LIKE ${_lit('%$term%')}',
      ];
      final digit = term.replaceAll(RegExp(r'[\s-]'), '');
      if (RegExp(r'^\d+$').hasMatch(digit)) {
        padan.add('NOKP LIKE ${_lit('%$digit%')}');
      }
      parts.add('(${padan.join(' OR ')})');
    }
    final m = mukim.trim().toUpperCase();
    if (m.isNotEmpty) parts.add('UPPER(MUKIM_TANAH) LIKE ${_lit('%$m%')}');
    if (lot.trim().isNotEmpty) parts.add(ArcGisService.lotNumberWhere(lot));
    final asas =
        '(${parts.isEmpty ? '1=1' : parts.join(' AND ')}) AND $_lotSebenar'
        "${jenis == JenisBerganda.pasti ? " AND NOKP IS NOT NULL AND NOKP <> ''" : ''}";

    final stats = await _gis({
      'where': asas,
      'groupByFieldsForStatistics': medan.join(','),
      'outStatistics': jsonEncode([
        {
          'statisticType': 'count',
          'onStatisticField': 'OBJECTID',
          'outStatisticFieldName': 'n',
        },
      ]),
      'having': 'COUNT(OBJECTID) > 1',
    });
    final calon = [
      for (final f in stats['features'] as List)
        f['attributes'] as Map<String, dynamic>,
    ]..sort((a, b) {
        final n = ((b['n'] as num?) ?? 0).compareTo((a['n'] as num?) ?? 0);
        return n != 0
            ? n
            : '${a['NO_LOT'] ?? ''}'.compareTo('${b['NO_LOT'] ?? ''}');
      });

    String key(Map<String, dynamic> a) =>
        medan.map((k) => '${a[k] ?? ''}'.trim()).join('|');
    String same(Map<String, dynamic> c, String k) =>
        c[k] == null ? '$k IS NULL' : "$k = ${_lit('${c[k]}')}";

    const sekali = 25, had = 20;
    final groups = <LotGroup>[];
    for (var i = 0; i < calon.length && groups.length < had; i += sekali) {
      final chunk = calon.skip(i).take(sekali).toList();
      final padan = [
        for (final c in chunk) '(${medan.map((k) => same(c, k)).join(' AND ')})',
      ];
      final body = await _gis({
        'where': '$asas AND (${padan.join(' OR ')})',
        'outFields': LotRecord.fields,
        'returnGeometry': 'false',
        'resultRecordCount': '1000',
        'orderByFields': 'NAMA',
      });
      final byKey = <String, List<Map<String, dynamic>>>{};
      for (final f in body['features'] as List) {
        final a = f['attributes'] as Map<String, dynamic>;
        byKey.putIfAbsent(key(a), () => []).add(a);
      }
      for (final c in chunk) {
        final ahli = byKey[key(c)] ?? const [];
        if (ahli.length < 2) continue;
        // A group one owner fills belongs under "pasti".
        if (jenis == JenisBerganda.mungkin &&
            {for (final a in ahli) a['NOKP']}.length < 2) {
          continue;
        }
        final ids = [for (final a in ahli) '${a['GlobalID']}'.toUpperCase()]
          ..sort();
        String t(String k) => (ahli.first[k] as String?)?.trim() ?? '';
        groups.add(
          LotGroup(
            kunci: ids.join(','),
            jenis: jenis,
            noLot: t('NO_LOT'),
            mukim: t('MUKIM_TANAH'),
            daerah: t('DAERAH'),
            negeri: t('NEGERI'),
            rekod: [for (final a in ahli) LotRecord.fromAttributes(a)],
          ),
        );
        if (groups.length >= had) break;
      }
    }
    return (groups: groups, total: calon.length);
  }

  /// Groups of [jenis] matching the search boxes, and how many the layer has
  /// in all.
  static Future<({List<LotGroup> groups, int total})> fetch(
    JenisBerganda jenis, {
    String name = '',
    String mukim = '',
    String lot = '',
  }) async {
    if (!kEmbedded) return _fetchGis(jenis, name, mukim, lot);
    final params = {
      'jenis': jenis.name,
      if (name.isNotEmpty) 'q': name,
      if (mukim.isNotEmpty) 'mukim': mukim,
      if (lot.isNotEmpty) 'lot': lot,
    };
    final Map<String, dynamic> body;
    if (kEmbedded) {
      body = await SmartMapApi.get('lot/berganda', params);
    } else {
      final res = await client
          .get(_url(params), headers: AuthService.apiHeaders)
          .timeout(_timeout);
      body = decode(res);
    }
    return (
      groups: [
        for (final g in body['data'] as List)
          LotGroup.fromJson(g as Map<String, dynamic>),
      ],
      total: (body['jumlah'] as num?)?.toInt() ?? 0,
    );
  }

  /// Sends the officer's choice: keep [keep], HQ removes the others.
  static Future<void> submit(
    LotGroup group,
    LotRecord keep, {
    String catatan = '',
  }) async {
    if (group.kunci.startsWith('contoh-')) return;
    final body = {
      'jenis': group.jenis.name,
      'global_ids': [for (final r in group.rekod) r.globalId],
      'simpan_global_id': keep.globalId,
      if (catatan.trim().isNotEmpty) 'catatan': catatan.trim(),
    };
    if (kEmbedded) {
      await SmartMapApi.post('lot/berganda', body);
      return;
    }
    final res = await client
        .post(
          _url(),
          headers: {
            ...AuthService.apiHeaders,
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    decode(res);
  }

  /// The body of a successful answer, or a message fit to show an officer.
  @visibleForTesting
  static Map<String, dynamic> decode(http.Response res) {
    final isJson = (res.headers['content-type'] ?? '').contains('json');
    if (!isJson) throw Exception('Pelayan SmartMap menghadapi masalah.');
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      final ralat = body['ralat'];
      throw Exception(
        (ralat is Map ? ralat['mesej'] : null) ??
            body['message'] ??
            'Permintaan ditolak oleh SmartMap.',
      );
    }
    return body;
  }
}
