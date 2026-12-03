import 'package:flutter/material.dart';

import 'smart_network_image_io.dart'
    if (dart.library.js_interop) 'smart_network_image_web.dart'
    as impl;

// CROSS-PLATFORM NETWORK IMAGE WIDGET
class SmartNetworkImage extends StatelessWidget {
  const SmartNetworkImage({
    super.key,
    required this.imageUrl,
    required this.placeholder,
    required this.errorWidget,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final Widget placeholder;
  final Widget errorWidget;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return impl.buildSmartNetworkImage(
      key: ValueKey<String>(imageUrl),
      imageUrl: imageUrl,
      placeholder: placeholder,
      errorWidget: errorWidget,
      width: width,
      height: height,
      fit: fit,
    );
  }
}
