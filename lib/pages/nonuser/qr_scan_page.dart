import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:teknisiku/pages/nonuser/teknisi_transaksi.dart';
import 'package:teknisiku/service/auth_service.dart';
import 'package:teknisiku/service/teknisi_service.dart';
import 'package:teknisiku/service/teknisi_transaksi_service.dart';

class QRScanPage extends StatefulWidget {
  const QRScanPage({super.key});

  @override
  State<QRScanPage> createState() => _QRScanPageState();
}

class _QRScanPageState extends State<QRScanPage> {
  bool _isScanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: const Text("Scan QR Code Transaksi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: MobileScannerController(
              detectionSpeed: DetectionSpeed.noDuplicates,
              facing: CameraFacing.back,
            ),
            onDetect: (capture) {
              if (_isScanned) return;
              
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                final String? code = barcode.rawValue;
                if (code != null) {
                  setState(() {
                    _isScanned = true;
                  });
                  _processScannedCode(code);
                  break;
                }
              }
            },
          ),
          // Overlay to make it look like a scanner
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFFF8C00), width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                "Arahkan kamera ke QR Code Transaksi",
                style: TextStyle(color: Colors.white, backgroundColor: Colors.black54),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processScannedCode(String code) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator(color: Color(0xFFFF8C00))),
    );

    try {
      final bool isTeknisi = AuthService.currentUserProfile?['role'] == 'teknisi';
      bool isCabangValid = true;
      String errorMsg = "";

      if (isTeknisi) {
        final userId = AuthService.currentUserProfile?['id_user'];
        if (userId != null) {
          final TeknisiService teknisiService = TeknisiService();
          final techProfile = await teknisiService.getDetailTeknisi(userId.toString());
          
          if (techProfile != null) {
            final idCabangTeknisi = techProfile['id_cabang']?.toString();
            
            final TeknisiTransaksiService trxService = TeknisiTransaksiService();
            final trxData = await trxService.getDetailTransaksi(code);
            
            if (trxData != null) {
              final idCabangTrx = trxData['id_cabang']?.toString();
              final bool isAktif = techProfile['status_aktif'] == true;
              
              if (!isAktif) {
                isCabangValid = false;
                errorMsg = "Akun teknisi Anda sedang dinonaktifkan. Akses ditolak.";
              } else if (idCabangTrx != null && idCabangTeknisi != null && idCabangTrx != idCabangTeknisi) {
                isCabangValid = false;
                errorMsg = "Transaksi ini untuk cabang lain. Anda tidak memiliki akses.";
              }
            } else {
               isCabangValid = false;
               errorMsg = "Transaksi tidak ditemukan atau QR tidak valid.";
            }
          }
        }
      }

      if (mounted) Navigator.pop(context); // Tutup loading

      if (!isCabangValid) {
        _showErrorDialog(errorMsg);
        return;
      }

      if (mounted) _showScanResult(code, isTeknisi);
    } catch (e) {
      if (mounted) {
         Navigator.pop(context);
         _showErrorDialog("Terjadi kesalahan: $e");
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text("Akses Ditolak", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(message, style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isScanned = false;
              });
            },
            child: const Text("Scan Lagi", style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  void _showScanResult(String code, bool isTeknisi) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("QR Terdeteksi", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("ID Transaksi / Kode:", style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 8),
            Text(code, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          if (isTeknisi)
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF8C00)),
              onPressed: () {
                Navigator.pop(context); // Tutup dialog
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TeknisiTransaksiPage(idTransaksi: code),
                  ),
                ).then((_) {
                  setState(() { _isScanned = false; });
                });
              },
              child: const Text("Buka Transaksi", style: TextStyle(color: Colors.white)),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isScanned = false;
              });
            },
            child: const Text("Scan Lagi", style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
