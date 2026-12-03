import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import 'smart_network_image.dart';

// PRODUCT IMAGE WIDGET
class ProductImageBox extends StatelessWidget {
  const ProductImageBox({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.iconSize = 40,
  });

  final String? imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: width,
        height: height,
        color: AppColors.surfaceSoft,
        child: (url == null || url.isEmpty)
            ? _buildPlaceholder()
            : SmartNetworkImage(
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
              ),
      ),
    );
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
