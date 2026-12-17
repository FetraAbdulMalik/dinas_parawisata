import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';

class DigitalBookCover extends StatelessWidget {
  final String url;
  final Uint8List? bytes;
  final double width;
  final double height;

  const DigitalBookCover({
    super.key,
    this.url = '',
    this.bytes,
    this.width = 56,
    this.height = 76,
  });

  @override
  Widget build(BuildContext context) {
    final Widget image = bytes != null
        ? Image.memory(
            bytes!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _placeholder(),
          )
        : url.isNotEmpty
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            : _placeholder();
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: width,
        height: height,
        child: image,
      ),
    );
  }

  Widget _placeholder() => Container(
        color: const Color(0xFFE9ECF1),
        child: const Center(
          child: Icon(Icons.menu_book_outlined, color: AppColors.green),
        ),
      );
}
