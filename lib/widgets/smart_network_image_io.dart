import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

Widget buildSmartNetworkImage({
  Key? key,
  required String imageUrl,
  required Widget placeholder,
  required Widget errorWidget,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  final isSvg = imageUrl.toLowerCase().split('?').first.endsWith('.svg');

  if (isSvg) {
    return SvgPicture.network(
      imageUrl,
      key: key,
      width: width,
      height: height,
      fit: fit,
      placeholderBuilder: (_) => placeholder,
      errorBuilder: (_, _, _) => errorWidget,
    );
  }

  return CachedNetworkImage(
    key: key,
    imageUrl: imageUrl,
    width: width,
    height: height,
    fit: fit,
    placeholder: (_, _) => placeholder,
    errorWidget: (_, _, _) => errorWidget,
  );
}
