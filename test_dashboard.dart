import 'package:supabase/supabase.dart';
void main() async {
  final supabase = SupabaseClient('https://sscqrvgfszvahkexzfeh.supabase.co', 'sb_publishable_GDfV81ebM5MYhwLMEWdYUQ_GjPXj16R');
  try {
    final ownerId = '6888cc24-09de-4e8d-afc7-1e5aea08d12d';
    final daftarCabangRaw = await supabase
        .from('cabang')
        .select('*, toko:id_toko(nama_toko, logo_toko, deskripsi)')
        .eq('id_owner', ownerId)
        .order('created_at', ascending: true);
    print("Daftar Cabang: ${daftarCabangRaw.length}");
    List<String> cabangIds = daftarCabangRaw.map((e) => (e['id_cabang']).toString()).toList();
    final teknisiRaw = await supabase.from('teknisi').select('id_teknisi, id_cabang, spesialisasi, pengguna(nama)').inFilter('id_cabang', cabangIds);
    print("Teknisi: ${teknisiRaw.length}");
  } catch (e) {
    print("ERROR: $e");
  }
}
