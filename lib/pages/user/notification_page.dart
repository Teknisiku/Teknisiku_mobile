import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:teknisiku/service/notification_service.dart';
import 'package:teknisiku/pages/user/invoice_detail_page.dart';
import 'package:teknisiku/pages/user/daftar_invoice.dart';
import 'package:teknisiku/pages/nonuser/cabang_page.dart';
import 'package:teknisiku/pages/nonuser/owner_teknisi_page.dart';
import 'package:teknisiku/pages/nonuser/cabang_page_detail.dart';
import 'package:teknisiku/pages/nonuser/owner_teknisi_detail_page.dart';
import 'package:teknisiku/service/teknisi_service.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final NotificationService _notificationService = NotificationService();
  Key _streamKey = UniqueKey();

  String _formatTime(String? createdAt) {
    if (createdAt == null) return '';
    try {
      final dateTime = DateTime.parse(createdAt).toLocal();
      return DateFormat('HH:mm').format(dateTime);
    } catch (e) {
      return '';
    }
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _streamKey = UniqueKey(); // Force recreate the stream
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020C1B),
      appBar: AppBar(
        title: const Text('Notifikasi', 
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF020C1B),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
            tooltip: 'Hapus Semua',
            onPressed: _showDeleteAllDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _handleRefresh,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: const Color(0xFFFF8C00),
        backgroundColor: const Color(0xFF0A192F),
        child: StreamBuilder<List<Map<String, dynamic>>>(
          key: _streamKey,
          stream: _notificationService.getNotificationStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView( // Wrap in ListView for RefreshIndicator
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: Center(
                      child: Text('Error: ${snapshot.error}', 
                          style: const TextStyle(color: Colors.red)),
                    ),
                  ),
                ],
              );
            }

            final notifications = snapshot.data ?? [];

            if (notifications.isEmpty) {
              return ListView(
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: const Center(
                      child: Text('Tidak ada notifikasi', 
                          style: TextStyle(color: Colors.white70, fontSize: 16)),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final item = notifications[index];
                final notifId = item['id'].toString();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Dismissible(
                    key: Key(notifId),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (direction) {
                      _handleDismiss(notifId);
                    },
                    child: _buildNotificationItem(
                      title: item['title'] ?? 'Notifikasi',
                      body: item['body'] ?? '',
                      time: _formatTime(item['created_at']),
                      isRead: item['is_read'] ?? false,
                      type: item['type'] ?? 'default',
                      onDelete: () => _showDeleteDialog(context, notifId),
                      onTap: () async {
                        // Mark read if needed
                        if (item['is_read'] == false) {
                          await _notificationService.markAsRead(notifId);
                        }

                        // Try to extract relation_id / transaksi id from common fields
                        String? trxId;
                        try {
                          if (item.containsKey('data') && item['data'] != null) {
                            final dataField = item['data'];
                            if (dataField is Map && dataField['id_transaksi'] != null) {
                              trxId = dataField['id_transaksi'].toString();
                            } else if (dataField is String) {
                              try {
                                final parsed = jsonDecode(dataField);
                                if (parsed is Map && parsed['id_transaksi'] != null) trxId = parsed['id_transaksi'].toString();
                                if (parsed is Map && parsed['relation_id'] != null && trxId == null) trxId = parsed['relation_id'].toString();
                              } catch (_) {}
                            }
                          }

                          if (trxId == null) {
                            if (item['relation_id'] != null) trxId = item['relation_id'].toString();
                            else if (item['id_transaksi'] != null) trxId = item['id_transaksi'].toString();
                            else if (item['ref_id'] != null) trxId = item['ref_id'].toString();
                          }
                        } catch (_) { trxId = null; }

                        String notifType = (item['type'] ?? 'default').toString().toLowerCase();

                        if (notifType == 'persetujuan_owner') {
                          // Pop back to first screen to refresh state
                          Navigator.of(context).popUntil((route) => route.isFirst);
                        } else if (notifType.contains('teknisi') || notifType.contains('melamar')) {
                          if (trxId != null && trxId.isNotEmpty) {
                            // Show loading dialog
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.orange)),
                            );
                            
                            // Fetch technician details
                            final teknisiDetail = await TeknisiService().getDetailTeknisi(trxId);
                            
                            if (context.mounted) {
                              Navigator.pop(context); // Close loading dialog
                              if (teknisiDetail != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => OwnerTeknisiDetailPage(teknisi: teknisiDetail),
                                  ),
                                );
                              } else {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => const OwnerTeknisiPage()));
                              }
                            }
                          } else {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const OwnerTeknisiPage()));
                          }
                        } else if (notifType.contains('cabang') || notifType.contains('approval') || notifType.contains('persetujuan')) {
                          if (trxId != null && trxId.isNotEmpty) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CabangPageDetail(idCabang: trxId!),
                              ),
                            );
                          } else {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const CabangPage()));
                          }
                        } else {
                          if (trxId != null && trxId.isNotEmpty) {
                            // Open invoice detail page
                            Navigator.push(context, MaterialPageRoute(builder: (_) => InvoiceDetailPage(idTransaksi: trxId!)));
                          } else {
                            // fallback: open invoice list
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const DaftarInvoicePage()));
                          }
                        }

                        // Auto-delete the notification after a short delay so UI disappears
                        Future.delayed(const Duration(seconds: 3), () async {
                          await _notificationService.deleteNotification(notifId);
                        });
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildNotificationItem({
    required String title,
    required String body,
    required String time,
    required bool isRead,
    required String type,
    required VoidCallback onDelete,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isRead ? const Color(0xFF0A192F) : const Color(0xFF14293D),
          borderRadius: BorderRadius.circular(16),
          border: isRead 
              ? Border.all(color: Colors.white10) 
              : Border.all(color: const Color(0xFFFF8C00).withOpacity(0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                type == 'user' ? Icons.person : (type == 'transaksi' ? Icons.receipt_long : Icons.notifications),
                color: Colors.white70,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(body, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text(time, style: const TextStyle(color: Colors.grey, fontSize: 10)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context, String notifId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Hapus", style: TextStyle(color: Colors.white)),
        content: const Text("Yakin ingin menghapus?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Hapus", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (result == true) {
      final success = await _notificationService.deleteNotification(notifId);
      if (success) {
        // If real-time stream is slow, we nudge it
        setState(() {
          _streamKey = UniqueKey();
        });
      }
    }
  }

  Future<void> _handleDismiss(String notifId) async {
    final success = await _notificationService.deleteNotification(notifId);
    if (!success) {
      setState(() {
        _streamKey = UniqueKey(); // Force refresh to restore item if delete failed
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gagal menghapus notifikasi"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Notifikasi berhasil dihapus"),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<void> _showDeleteAllDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A192F),
        title: const Text("Hapus Semua", style: TextStyle(color: Colors.white)),
        content: const Text("Yakin ingin menghapus semua notifikasi?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Hapus", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (result == true) {
      final success = await _notificationService.deleteAllNotifications();
      if (success) {
        setState(() {
          _streamKey = UniqueKey();
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Semua notifikasi berhasil dihapus"),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Gagal menghapus semua notifikasi"),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}