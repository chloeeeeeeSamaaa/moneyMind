import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/storage_service.dart';

/// Call this anywhere: ImagePreview.show(context, imagePath)
/// Supports both remote URLs and local file paths.
class ImagePreview {
  static void show(BuildContext context, String imagePath) {
    if (imagePath.isEmpty) return;
    Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black87,
      barrierDismissible: true,
      pageBuilder: (_, __, ___) => _ImagePreviewPage(imagePath: imagePath),
    ));
  }
}

class _ImagePreviewPage extends StatelessWidget {
  final String imagePath;
  const _ImagePreviewPage({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    final isLocal = StorageService.isLocalPath(imagePath);

    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Hero(
            tag: imagePath,
            child: InteractiveViewer(
              child: isLocal
                  ? Image.file(
                      File(imagePath),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, e) => const Icon(
                          Icons.broken_image, color: Colors.white, size: 48),
                    )
                  : CachedNetworkImage(
                      imageUrl: imagePath,
                      fit: BoxFit.contain,
                      placeholder: (_, __) => const CircularProgressIndicator(
                          color: Colors.white),
                      errorWidget: (_, __, e) => const Icon(
                          Icons.broken_image, color: Colors.white, size: 48),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
