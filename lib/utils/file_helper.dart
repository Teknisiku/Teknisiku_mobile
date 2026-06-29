import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;

class FileHelper {
  static const int maxSize = 2 * 1024 * 1024; // 2 MB

  // Digunakan untuk Image Picker (Galeri / Kamera)
  static Future<XFile?> pickImageWithValidation(BuildContext context, ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    // Gunakan imageQuality awal 85 agar file dari kamera yang besar bisa terkompres sedikit sejak awal
    final XFile? pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1200,
      maxHeight: 1200,
    );

    if (pickedFile == null) return null;

    File file = File(pickedFile.path);
    int length = await file.length();
    
    // Validasi Ekstensi
    String ext = file.path.split('.').last.toLowerCase();
    if (ext != 'jpg' && ext != 'jpeg' && ext != 'png') {
      if (context.mounted) _showError(context, 'Hanya file JPG, JPEG, dan PNG yang diperbolehkan.');
      return null;
    }

    if (length > maxSize) {
      if (context.mounted) _showWarning(context, 'Ukuran gambar > 2 MB. Sedang menyesuaikan ukuran...');
      File? compressedFile = await _compressImage(file);
      if (compressedFile == null) {
        if (context.mounted) _showError(context, 'Gagal mengompresi gambar. Harap pilih gambar lain yang lebih kecil.');
        return null;
      }
      return XFile(compressedFile.path);
    }

    return pickedFile;
  }

  // Digunakan untuk Image Picker (Multiple Image)
  static Future<List<XFile>> pickMultiImageWithValidation(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> pickedFiles = await picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1200,
      maxHeight: 1200,
    );

    if (pickedFiles.isEmpty) return [];

    List<XFile> validatedFiles = [];
    bool hasShownWarning = false;

    for (var pickedFile in pickedFiles) {
      File file = File(pickedFile.path);
      
      // Validasi Ekstensi
      String ext = file.path.split('.').last.toLowerCase();
      if (ext != 'jpg' && ext != 'jpeg' && ext != 'png') {
        if (context.mounted) _showError(context, 'Beberapa file dilewati. Hanya file JPG, JPEG, dan PNG yang diperbolehkan.');
        continue;
      }

      int length = await file.length();
      if (length > maxSize) {
        if (!hasShownWarning) {
          if (context.mounted) _showWarning(context, 'Menyesuaikan ukuran gambar yang melebihi 2 MB...');
          hasShownWarning = true;
        }
        
        File? compressedFile = await _compressImage(file);
        if (compressedFile == null) {
          if (context.mounted) _showError(context, 'Gagal mengompresi salah satu gambar. Gambar tersebut dilewati.');
          continue;
        }
        validatedFiles.add(XFile(compressedFile.path));
      } else {
        validatedFiles.add(pickedFile);
      }
    }

    return validatedFiles;
  }

  // Digunakan untuk File Picker (Document)
  static Future<FilePickerResult?> pickFileWithValidation(BuildContext context) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );

    if (result == null) return null;

    final platformFile = result.files.single;
    String ext = platformFile.extension?.toLowerCase() ?? '';
    
    if (!['pdf', 'jpg', 'jpeg', 'png'].contains(ext)) {
       if (context.mounted) _showError(context, 'File tidak diizinkan. Hanya PDF, JPG, JPEG, dan PNG.');
       return null;
    }

    File? file;
    if (platformFile.path != null) {
      file = File(platformFile.path!);
    }
    
    int length = platformFile.size;
    if (length > maxSize) {
      if (ext == 'pdf') {
        if (context.mounted) _showError(context, 'Ukuran file PDF tidak boleh lebih dari 2 MB.');
        return null;
      } else {
        // Jika berupa gambar dan size > 2MB, maka dikompres
        if (file != null) {
          if (context.mounted) _showWarning(context, 'Ukuran gambar > 2 MB. Sedang menyesuaikan ukuran...');
          File? compressedFile = await _compressImage(file);
          if (compressedFile == null) {
             if (context.mounted) _showError(context, 'Gagal mengompresi gambar. Harap pilih gambar lain yang lebih kecil.');
             return null;
          }
          final bytes = await compressedFile.readAsBytes();
          
          return FilePickerResult([
            PlatformFile(
              name: 'compressed_${DateTime.now().millisecondsSinceEpoch}.jpg',
              size: bytes.length,
              bytes: bytes,
              path: compressedFile.path,
            )
          ]);
        }
      }
    }

    return result;
  }

  static Future<File?> _compressImage(File file) async {
    try {
      final bytes = await file.readAsBytes();
      
      // Menggunakan compute agar proses kompresi berjalan di Isolate terpisah
      // sehingga tidak memblokir main UI thread dan menghindari aplikasi freeze/crash.
      final compressedBytes = await compute(_compressInIsolate, bytes);
      if (compressedBytes == null) return null;

      // Simpan di temporary direktori sistem
      final targetPath = "${Directory.systemTemp.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg";
      File targetFile = File(targetPath);
      await targetFile.writeAsBytes(compressedBytes);
      
      return targetFile;
    } catch (e) {
      return null;
    }
  }

  // Fungsi kompresi yang dijalankan di luar Main Thread
  static List<int>? _compressInIsolate(Uint8List bytes) {
    try {
      img.Image? image = img.decodeImage(bytes);
      if (image == null) return null;

      List<int> compressedBytes = img.encodeJpg(image, quality: 75);
      
      // Jika ukuran masih melebihi 2MB, lakukan resize dimensi.
      if (compressedBytes.length > 2 * 1024 * 1024) {
        img.Image resized = img.copyResize(image, width: image.width ~/ 2);
        compressedBytes = img.encodeJpg(resized, quality: 75);
      }
      
      return compressedBytes;
    } catch (e) {
      return null;
    }
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  static void _showWarning(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.orange),
    );
  }
}
