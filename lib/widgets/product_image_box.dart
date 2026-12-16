import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import 'smart_network_image.dart';

// PRODUCT IMAGE WIDGET
class ProductImageBox extends StatelessWidget {
  const ProductImageBox({
    super.key,
    required this.imageUrl,
    this.imageBase64,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.iconSize = 40,
  });

  final String? imageUrl;
  final String? imageBase64;
  final double? width;
  final double? height;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final memoryBytes = _decodeBase64(imageBase64);
    final url = imageUrl?.trim();

    Widget content;
    if (memoryBytes != null) {
      content = Image.memory(
        memoryBytes,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    } else if (url == null || url.isEmpty) {
      content = _buildPlaceholder();
    } else {
      content = SmartNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        placeholder: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
        errorWidget: _buildPlaceholder(),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceSoft,
        child: content,
      ),
    );
  }

  static Uint8List? _decodeBase64(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return base64Decode(raw.trim());
    } catch (_) {
      return null;
    }
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Icon(
        Icons.devices_other_rounded,
        size: iconSize,
        color: AppColors.primary.withValues(alpha: 0.7),
      ),
    );
  }
}
