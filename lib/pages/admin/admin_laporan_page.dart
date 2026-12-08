
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdminLaporanPage extends StatefulWidget {
  const AdminLaporanPage({super.key});

  @override
  State<AdminLaporanPage> createState() => _AdminLaporanPageState();
}

class _AdminLaporanPageState extends State<AdminLaporanPage> {
  static const Color primary = Color(0xFF0F766E);
  static const Color primaryLight = Color(0xFFE6F4F2);
  static const Color background = Color(0xFFF4F7FA);
  static const Color textColor = Color(0xFF172033);
  static const Color muted = Color(0xFF64748B);

  static const String apiUrl =
      'http://10.0.2.2/myekskul_api/laporan/';

  bool isLoading = true;
  bool isError = false;
  bool isExporting = false; 

  String errorMessage = '';

  Map<String, dynamic> ringkasan = {};
  List<dynamic> pendaftaran = [];
  List<dynamic> rekapEkskul = [];
  List<dynamic> daftarEkskul = [];

  DateTime? tanggalMulai;
  DateTime? tanggalSelesai;
  int? ekskulTerpilih;

  @override
  void initState() {
    super.initState();
    ambilLaporan();
  }

  String nilai(dynamic value) {
    if (value == null || value.toString().isEmpty) return '-';
    return value.toString();
  }

  String formatTanggal(DateTime date) {
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];

    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  String tanggalApi(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> ambilLaporan() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      isError = false;
    });

    try {
      final params = <String, String>{};

      if (tanggalMulai != null) {
        params['tanggal_mulai'] = tanggalApi(tanggalMulai!);
      }

      if (tanggalSelesai != null) {
        params['tanggal_selesai'] = tanggalApi(tanggalSelesai!);
      }

      if (ekskulTerpilih != null) {
        params['ekskul_id'] = ekskulTerpilih.toString();
      }

      final uri = Uri.parse(apiUrl).replace(
        queryParameters: params.isEmpty ? null : params,
      );

      final response = await http.get(uri).timeout(
        const Duration(seconds: 30),
      );

      if (response.statusCode != 200) {
        throw Exception('Server error: ${response.statusCode}');
      }

      final result = jsonDecode(response.body);

      if (result['success'] != true) {
        throw Exception(result['message'] ?? 'Gagal mengambil laporan');
      }

      final data = result['data'];

      if (!mounted) return;

      setState(() {
        ringkasan = Map<String, dynamic>.from(
          data['ringkasan'] ?? {},
        );

        pendaftaran = List<dynamic>.from(
          data['pendaftaran'] ?? [],
        );

        rekapEkskul = List<dynamic>.from(
          data['rekap_ekskul'] ?? [],
        );

        daftarEkskul = List<dynamic>.from(
          data['daftar_ekskul'] ?? [],
        );

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        isError = true;
        errorMessage = e.toString();
      });
    }
  }


Future<void> unduhLaporan(String format) async {
  if (isExporting) return;

  setState(() => isExporting = true);

  try {
    final params = <String, String>{};

    if (tanggalMulai != null) {
      params['tanggal_mulai'] = tanggalApi(tanggalMulai!);
    }

    if (tanggalSelesai != null) {
      params['tanggal_selesai'] = tanggalApi(tanggalSelesai!);
    }

    if (ekskulTerpilih != null) {
      params['ekskul_id'] = ekskulTerpilih.toString();
    }

    final uri = Uri.parse(
      '${apiUrl}${format == 'excel' ? 'excel.php' : 'pdf.php'}',
    ).replace(
      queryParameters: params.isEmpty ? null : params,
    );

    final response = await http.get(uri).timeout(
      const Duration(seconds: 60),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal mengunduh laporan');
    }

    final directory = await getApplicationDocumentsDirectory();

    final extension = format == 'excel' ? 'xlsx' : 'pdf';

    final file = File(
      '${directory.path}/laporan_myekskul_${DateTime.now().millisecondsSinceEpoch}.$extension',
    );

    await file.writeAsBytes(response.bodyBytes);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Laporan $extension berhasil diunduh'),
      ),
    );

    await OpenFilex.open(file.path);
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Gagal: $e')),
    );
  } finally {
    if (mounted) {
      setState(() => isExporting = false);
    }
  }
}


  Future<void> pilihTanggal(bool mulai) async {
    final sekarang = DateTime.now();

    final hasil = await showDatePicker(
      context: context,
      initialDate: mulai
          ? tanggalMulai ?? tanggalSelesai ?? sekarang
          : tanggalSelesai ?? tanggalMulai ?? sekarang,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (hasil == null || !mounted) return;

    setState(() {
      if (mulai) {
        tanggalMulai = hasil;
        if (tanggalSelesai != null &&
            tanggalSelesai!.isBefore(hasil)) {
          tanggalSelesai = null;
        }
      } else {
        if (tanggalMulai != null &&
            hasil.isBefore(tanggalMulai!)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tanggal selesai tidak boleh sebelum tanggal mulai'),
            ),
          );
          return;
        }
        tanggalSelesai = hasil;
      }
    });

    ambilLaporan();
  }

  void resetFilter() {
    setState(() {
      tanggalMulai = null;
      tanggalSelesai = null;
      ekskulTerpilih = null;
    });
    ambilLaporan();
  }

  // HEADER
  Widget headerLaporan() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0F766E),
            Color(0xFF159A8C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Laporan Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Pantau dan kelola seluruh data '
                  'ekstrakurikuler MyEkskul.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.17),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.analytics_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Rekap Data MyEkskul',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.17),
              borderRadius: BorderRadius.circular(19),
            ),
            child: const Icon(
              Icons.insert_chart_rounded,
              color: Colors.white,
              size: 35,
            ),
          ),
        ],
      ),
    );
  }

  // JUDUL BAGIAN
  Widget judulBagian(
    String judul, {
    String? subtitle,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  // STATISTIK
  
Widget kartuStatistik(
  String judul,
  dynamic angka,
  IconData icon,
  Color warna,
) {
  return Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: const Color(0xFFE8EEF2),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: warna.withValues(alpha: 0.07),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: warna.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: warna,
                size: 22,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.trending_up_rounded,
              color: warna.withValues(alpha: 0.45),
              size: 19,
            ),
          ],
        ),

        const Spacer(),

        Text(
          '${angka ?? 0}',
          style: TextStyle(
            color: warna,
            fontSize: 27,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          judul,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}


  Widget statistikSection() {
    final data = [
      {
        'judul': 'Total Siswa',
        'angka': ringkasan['total_siswa'],
        'icon': Icons.people_alt_rounded,
        'warna': const Color(0xFF2563EB),
      },
      {
        'judul': 'Ekskul Aktif',
        'angka': ringkasan['ekskul_aktif'],
        'icon': Icons.groups_rounded,
        'warna': primary,
      },
      {
        'judul': 'Total Pendaftaran',
        'angka': ringkasan['total_pendaftaran'],
        'icon': Icons.assignment_rounded,
        'warna': const Color(0xFF7C3AED),
      },
      {
        'judul': 'Menunggu',
        'angka': ringkasan['menunggu'],
        'icon': Icons.hourglass_top_rounded,
        'warna': const Color(0xFFD97706),
      },
      {
        'judul': 'Disetujui',
        'angka': ringkasan['disetujui'],
        'icon': Icons.check_circle_rounded,
        'warna': const Color(0xFF16A34A),
      },
      {
        'judul': 'Ditolak',
        'angka': ringkasan['ditolak'],
        'icon': Icons.cancel_rounded,
        'warna': const Color(0xFFDC2626),
      },
    ];

    return Column(
      children: [
        judulBagian(
          'Ringkasan Data',
          subtitle: 'Statistik keseluruhan MyEkskul',
        ),
        GridView.builder(
          itemCount: data.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 150,
          ),
          itemBuilder: (context, index) {
            final item = data[index];

            return kartuStatistik(
              item['judul'] as String,
              item['angka'],
              item['icon'] as IconData,
              item['warna'] as Color,
            );
          },
        ),
      ],
    );
  }

  // FILTER
  Widget filterCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE9EEF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          judulBagian(
            'Filter Laporan',
            subtitle: 'Pilih periode dan ekstrakurikuler',
            trailing: IconButton(
              onPressed: resetFilter,
              tooltip: 'Reset filter',
              icon: const Icon(
                Icons.restart_alt_rounded,
                color: primary,
              ),
            ),
          ),
          const Text(
            'Periode Laporan',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _filterTanggal(
                  'Tanggal Mulai',
                  tanggalMulai,
                  () => pilihTanggal(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _filterTanggal(
                  'Tanggal Selesai',
                  tanggalSelesai,
                  () => pilihTanggal(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          const Text(
            'Ekstrakurikuler',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 9),
          DropdownButtonFormField<int?>(
            value: ekskulTerpilih,
            isExpanded: true,
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.groups_rounded,
                color: primary,
                size: 21,
              ),
              filled: true,
              fillColor: background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(
                  color: Color(0xFFE7EDF1),
                ),
              ),
            ),
            hint: const Text('Semua Ekstrakurikuler'),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('Semua Ekstrakurikuler'),
              ),
              ...daftarEkskul.map((item) {
                return DropdownMenuItem<int?>(
                  value: int.tryParse(item['id'].toString()),
                  child: Text(item['nama'].toString()),
                );
              }),
            ],
            onChanged: (value) {
              setState(() => ekskulTerpilih = value);
              ambilLaporan();
            },
          ),
        ],
      ),
    );
  }

  Widget _filterTanggal(
    String label,
    DateTime? tanggal,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFE7EDF1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  color: primary,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tanggal == null
                        ? 'Pilih tanggal'
                        : formatTanggal(tanggal),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // BADGE STATUS
  Widget statusBadge(String status) {
    Color warna;
    Color latar;

    switch (status.toLowerCase()) {
      case 'disetujui':
        warna = const Color(0xFF15803D);
        latar = const Color(0xFFDCFCE7);
        break;
      case 'ditolak':
        warna = const Color(0xFFDC2626);
        latar = const Color(0xFFFEE2E2);
        break;
      default:
        warna = const Color(0xFFD97706);
        latar = const Color(0xFFFEF3C7);
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: warna,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // REKAP EKSKUL
  

Widget rekapCard(Map<String, dynamic> item) {
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 11,
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: const Color(0xFFE9EEF3),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                nilai(item['nama_ekskul']),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
            ),
            Text(
              '${item['total_pendaftar'] ?? 0} pendaftar',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Pembina: ${nilai(item['pembina'])}',
          style: const TextStyle(
            fontSize: 10,
            color: muted,
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            _statusText(
              'Menunggu',
              item['menunggu'],
              const Color(0xFFD97706),
            ),
            const SizedBox(width: 15),
            _statusText(
              'Disetujui',
              item['disetujui'],
              const Color(0xFF16A34A),
            ),
            const SizedBox(width: 15),
            _statusText(
              'Ditolak',
              item['ditolak'],
              const Color(0xFFDC2626),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _statusText(
  String label,
  dynamic angka,
  Color warna,
) {
  return Expanded(
    child: Row(
      children: [
        Text(
          '${angka ?? 0}',
          style: TextStyle(
            color: warna,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: muted,
              fontSize: 9,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _rekapMini(
  String label,
  dynamic angka,
  Color warna,
  Color latar,
) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        children: [
          Text(
            '${angka ?? 0}',
            style: TextStyle(
              color: warna,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: warna,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _angkaStatus(
    String label,
    dynamic angka,
    Color warna,
    Color latar,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        children: [
          Text(
            '${angka ?? 0}',
            style: TextStyle(
              color: warna,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: warna,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // DETAIL PENDAFTARAN
  Widget pendaftaranCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE9EEF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nilai(item['nama']),
                      style: const TextStyle(
                        color: textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'NIS: ${nilai(item['nis'])}',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              statusBadge(nilai(item['status'])),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _detailRow('Kelas', nilai(item['kelas'])),
                _detailRow(
                  'Ekstrakurikuler',
                  nilai(item['nama_ekskul']),
                ),
                _detailRow('No. HP', nilai(item['no_hp'])),
                _detailRow(
                  'Tanggal daftar',
                  nilai(item['tanggal_daftar']),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Alasan Pendaftaran',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            nilai(item['alasan']),
            style: const TextStyle(
              fontSize: 11,
              color: muted,
              height: 1.6,
            ),
          ),
          if (item['catatan_admin'] != null &&
              item['catatan_admin'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7E6),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                'Catatan Admin: ${item['catatan_admin']}',
                style: const TextStyle(
                  color: Color(0xFF92400E),
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 10,
              ),
            ),
          ),
          const Text(
            ': ',
            style: TextStyle(fontSize: 10),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: textColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // DATA KOSONG
  Widget bagianKosong(String pesan) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE9EEF3)),
      ),
      child: Column(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: const BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inbox_rounded,
              color: Color(0xFF94A3B8),
              size: 28,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            pesan,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ERROR
  Widget halamanError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 55,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 15),
            const Text(
              'Gagal Memuat Laporan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: ambilLaporan,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 19,
            color: textColor,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Laporan Admin',
              style: TextStyle(
                color: textColor,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Rekap data MyEkskul',
              style: TextStyle(
                color: muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: isLoading ? null : ambilLaporan,
            tooltip: 'Muat ulang',
            icon: const Icon(
              Icons.refresh_rounded,
              color: primary,
            ),
          ),
          const SizedBox(width: 7),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: primary),
            )
          : isError
              ? halamanError()
              : RefreshIndicator(
                  onRefresh: ambilLaporan,
                  color: primary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      16, 18, 16, 30,
                    ),
                    children: [
                      headerLaporan(),

                      const SizedBox(height: 25),

                      Row(
  children: [
    Expanded(
      child: ElevatedButton.icon(
        onPressed: isExporting
            ? null
            : () => unduhLaporan('excel'),
        icon: const Icon(Icons.table_view_rounded),
        label: const Text('Download Excel'),
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    ),
    const SizedBox(width: 10),
    Expanded(
      child: ElevatedButton.icon(
        onPressed: isExporting
            ? null
            : () => unduhLaporan('pdf'),
        icon: const Icon(Icons.picture_as_pdf_rounded),
        label: const Text('Download PDF'),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFDC2626),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    ),
  ],
),

if (isExporting)
  const Padding(
    padding: EdgeInsets.all(12),
    child: Center(
      child: CircularProgressIndicator(color: primary),
    ),
  ),

const SizedBox(height: 25),

                      statistikSection(),

                      const SizedBox(height: 25),

                      filterCard(),

                      const SizedBox(height: 25),

                      judulBagian(
                        'Rekap Per Ekstrakurikuler',
                        subtitle: 'Jumlah pendaftar berdasarkan status',
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${rekapEkskul.length} Ekskul',
                            style: const TextStyle(
                              color: primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                      if (rekapEkskul.isEmpty)
                        bagianKosong(
                          'Belum ada data ekstrakurikuler',
                        )
                      else
                        ...rekapEkskul.map(
                          (item) => rekapCard(
                            Map<String, dynamic>.from(item),
                          ),
                        ),

                      const SizedBox(height: 15),

                      judulBagian(
                        'Detail Pendaftaran',
                        subtitle:
                            '${pendaftaran.length} data pendaftaran ditemukan',
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${pendaftaran.length} Data',
                            style: const TextStyle(
                              color: Color(0xFF2563EB),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                      if (pendaftaran.isEmpty)
                        bagianKosong(
                          'Tidak ada pendaftaran pada filter ini',
                        )
                      else
                        ...pendaftaran.map(
                          (item) => pendaftaranCard(
                            Map<String, dynamic>.from(item),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
