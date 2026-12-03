import 'dart:async';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

Widget buildSmartNetworkImage({
  Key? key,
  required String imageUrl,
  required Widget placeholder,
  required Widget errorWidget,
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  return _WebHtmlImage(
    key: key,
    imageUrl: imageUrl,
    placeholder: placeholder,
    errorWidget: errorWidget,
    width: width,
    height: height,
    fit: fit,
  );
}

// WEB HTML IMAGE RENDERER
class _WebHtmlImage extends StatefulWidget {
  const _WebHtmlImage({
    super.key,
    required this.imageUrl,
    required this.placeholder,
    required this.errorWidget,
    this.width,
    this.height,
    required this.fit,
  });

  final String imageUrl;
  final Widget placeholder;
  final Widget errorWidget;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  State<_WebHtmlImage> createState() => _WebHtmlImageState();
}

class _WebHtmlImageState extends State<_WebHtmlImage> {
  bool _isLoaded = false;
  bool _hasError = false;
  StreamSubscription<web.Event>? _loadSub;
  StreamSubscription<web.Event>? _errorSub;

  @override
  void dispose() {
    _loadSub?.cancel();
    _errorSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: widget.errorWidget,
      );
    }

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          HtmlElementView.fromTagName(
            tagName: 'img',
            onElementCreated: (Object element) {
              final img = element as web.HTMLImageElement;
              img.style.width = '100%';
              img.style.height = '100%';
              img.style.objectFit = widget.fit == BoxFit.contain
                  ? 'contain'
                  : 'cover';
              img.style.display = 'block';
              img.style.border = 'none';
              img.style.pointerEvents = 'none';

              _loadSub?.cancel();
              _errorSub?.cancel();

              // IMAGE LOAD & ERROR LISTENERS
              _loadSub = img.onLoad.listen((_) {
                if (mounted && !_isLoaded) {
                  setState(() {
                    _isLoaded = true;
                  });
                }
              });
              _errorSub = img.onError.listen((_) {
                if (mounted && !_hasError) {
                  setState(() {
                    _hasError = true;
                  });
                }
              });

              img.src = widget.imageUrl;

              if (img.complete && img.naturalWidth > 0) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && !_isLoaded) {
                    setState(() {
                      _isLoaded = true;
                    });
                  }
                });
              }
            },
          ),
          if (!_isLoaded) widget.placeholder,
        ],
      ),
    );
  }
}
