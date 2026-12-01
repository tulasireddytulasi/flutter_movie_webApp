import 'dart:convert';

import 'package:flutter/material.dart';

class BlogArticleImage extends StatelessWidget {
  const BlogArticleImage({super.key, required this.data, this.aspectRatio});
  final Map<String, dynamic> data;
  final double? aspectRatio;

  @override
  Widget build(BuildContext context) {
    final caption = data['caption'] as String? ?? '';
    final image = Image.memory(
      base64Decode(data['bytes'] as String),
      width: double.infinity,
      fit: aspectRatio == null ? BoxFit.contain : BoxFit.cover,
      errorBuilder: (_, error, stack) => const SizedBox(
        height: 100,
        child: Center(child: Text('Image unavailable')),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Align(
        alignment: switch (data['alignment']) {
          'left' => Alignment.centerLeft,
          'right' => Alignment.centerRight,
          _ => Alignment.center,
        },
        child: FractionallySizedBox(
          widthFactor: data['wide'] == true ? 1 : .78,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: aspectRatio == null
                    ? image
                    : AspectRatio(aspectRatio: aspectRatio!, child: image),
              ),
              if (caption.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
