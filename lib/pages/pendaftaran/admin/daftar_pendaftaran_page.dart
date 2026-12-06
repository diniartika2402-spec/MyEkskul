
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class DaftarPendaftaranPage extends StatefulWidget {
  const DaftarPendaftaranPage({super.key});

  @override
  State<DaftarPendaftaranPage> createState() =>
      _DaftarPendaftaranPageState();
}

class _DaftarPendaftaranPageState
    extends State<DaftarPendaftaranPage> {

  static const Color teal = Color(0xFF0F766E);
  static const Color tealDark = Color(0xFF115E59);
  static const Color background = Color(0xFFF4F7F7);

  static const String baseUrl =
      'http://10.0.2.2/myekskul_api';

  List<dynamic> daftarPendaftaran = [];

  bool isLoading = true;
bool isUpdatingStatus = false;
String? errorMessage;

  String filterStatus = 'semua';

  @override
  void initState() {
    super.initState();
    _ambilPendaftaran();
  }

  // ==========================================
  // MENGAMBIL DATA PENDAFTARAN DARI PHP
  // ==========================================

  Future<void> _ambilPendaftaran() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/pendaftaran/admin/get.php',
      ).replace(
        queryParameters: filterStatus == 'semua'
            ? null
            : {'status': filterStatus},
      );

      final response = await http.get(uri).timeout(
        const Duration(seconds: 15),
      );

      final data = jsonDecode(response.body);

      if (data is! Map ||
          response.statusCode != 200 ||
          data['success'] != true) {
        throw Exception(
          data is Map
              ? data['message'] ?? 'Gagal mengambil data'
              : 'Respons server tidak valid',
        );
      }

      if (!mounted) return;

      setState(() {
        daftarPendaftaran = data['data'] ?? [];
        isLoading = false;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // ==========================================
  // MENGUBAH STATUS PENDAFTARAN
  // ==========================================

  
Future<void> _ubahStatus({
  required String id,
  required String status,
  required String catatan,
}) async {
  if (isUpdatingStatus) return;

  setState(() {
    isUpdatingStatus = true;
  });

  try {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/pendaftaran/admin/update_status.php',
      ),
      body: {
        'id': id,
        'status': status,
        'catatan_admin': catatan,
      },
    ).timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if (data is! Map ||
        response.statusCode != 200 ||
        data['success'] != true) {
      throw Exception(
        data is Map
            ? data['message'] ?? 'Gagal mengubah status'
            : 'Respons server tidak valid',
      );
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          data['message'] ?? 'Status berhasil diperbarui',
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );

    await _ambilPendaftaran();

  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gagal: $e'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  } finally {
    if (mounted) {
      setState(() {
        isUpdatingStatus = false;
      });
    }
  }
}


  

Future<void> _dialogUbahStatus(
  Map<String, dynamic> item,
  String status,
) async {
  final catatanController = TextEditingController();
  final bool ditolak = status == 'ditolak';

  String? pesanError;
  String? catatan;

  try {
    catatan = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (contextDialog, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                ditolak
                    ? 'Tolak Pendaftaran'
                    : 'Setujui Pendaftaran',
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ditolak
                        ? 'Apakah kamu yakin ingin menolak pendaftaran ${item['nama']}?'
                        : 'Apakah kamu yakin ingin menyetujui pendaftaran ${item['nama']}?',
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Catatan Admin',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: catatanController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: ditolak
                          ? 'Tuliskan alasan penolakan...'
                          : 'Tambahkan catatan (opsional)...',
                      errorText: pesanError,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        ditolak ? Colors.red : teal,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final isiCatatan =
                        catatanController.text.trim();

                    if (ditolak && isiCatatan.isEmpty) {
                      setDialogState(() {
                        pesanError =
                            'Alasan penolakan wajib diisi';
                      });
                      return;
                    }

                    Navigator.of(dialogContext).pop(
                      isiCatatan,
                    );
                  },
                  child: Text(
                    ditolak ? 'Tolak' : 'Setujui',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  } finally {
    catatanController.dispose();
  }

  if (!mounted || catatan == null) return;

  await _ubahStatus(
    id: item['id'].toString(),
    status: status,
    catatan: catatan,
  );
}


  // ==========================================
  // WARNA STATUS
  // ==========================================

  Color _warnaStatus(String status) {
    switch (status) {
      case 'disetujui':
        return Colors.green;

      case 'ditolak':
        return Colors.red;

      default:
        return Colors.orange;
    }
  }

  // ==========================================
  // TAMPILAN STATUS
  // ==========================================

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: _warnaStatus(status).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: _warnaStatus(status),
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // ==========================================
  // KARTU PENDAFTARAN
  // ==========================================

  Widget _buildCard(Map<String, dynamic> item) {
    final status = item['status']?.toString() ?? 'menunggu';

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5ECEA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item['nama']?.toString() ?? '-',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF203331),
                  ),
                ),
              ),
              _statusBadge(status),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            item['nama_ekskul']?.toString() ?? '-',
            style: const TextStyle(
              color: teal,
              fontWeight: FontWeight.w700,
            ),
          ),

          const Divider(height: 24),

          _infoRow('NIS', item['nis']),
          _infoRow('Kelas', item['kelas']),
          _infoRow('Nomor HP', item['no_hp']),
          _infoRow('Tanggal', item['tanggal_daftar']),

          const SizedBox(height: 12),

          const Text(
            'Alasan Mengikuti:',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            item['alasan']?.toString() ?? '-',
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Colors.black87,
            ),
          ),

          if (item['catatan_admin'] != null &&
              item['catatan_admin'].toString().isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Catatan Admin:',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              item['catatan_admin'].toString(),
              style: const TextStyle(fontSize: 13),
            ),
          ],

          if (status == 'menunggu') ...[
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isUpdatingStatus
    ? null
    : () {
        _dialogUbahStatus(item, 'ditolak');
      },
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 17,
                    ),
                    label: const Text('Tolak'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(
                        color: Colors.red,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isUpdatingStatus
    ? null
    : () {
        _dialogUbahStatus(item, 'disetujui');
      },
                    icon: const Icon(
                      Icons.check_rounded,
                      size: 17,
                    ),
                    label: const Text('Setujui'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // FILTER STATUS
  // ==========================================

  Widget _buildFilter() {
    final filters = [
      'semua',
      'menunggu',
      'disetujui',
      'ditolak',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = filterStatus == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(
                filter[0].toUpperCase() +
                    filter.substring(1),
              ),
              selected: selected,
              selectedColor: teal,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (_) {
                setState(() {
                  filterStatus = filter;
                });
                _ambilPendaftaran();
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // BUILD
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        title: const Text(
          'Daftar Pendaftaran',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: teal,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _ambilPendaftaran,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kelola Pendaftaran Siswa',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF203331),
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Text(
                    'Periksa dan kelola pengajuan ekstrakurikuler siswa.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),

                  const SizedBox(height: 18),

                  _buildFilter(),
                ],
              ),
            ),

            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: teal,
                      ),
                    )
                  : errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 45,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  errorMessage!,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: _ambilPendaftaran,
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : daftarPendaftaran.isEmpty
                          ? const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    size: 55,
                                    color: Colors.grey,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Belum ada pendaftaran',
                                    style: TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _ambilPendaftaran,
                              color: teal,
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 25,
                                ),
                                itemCount: daftarPendaftaran.length,
                                itemBuilder: (context, index) {
                                  final item =
                                      Map<String, dynamic>.from(
                                    daftarPendaftaran[index],
                                  );

                                  return _buildCard(item);
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
