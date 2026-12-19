import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/actors_info_provider.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/core/utils/common_functions.dart';
import 'package:moviewebapp/app/views/image_preview_screen/image_preview_screen.dart';
import 'package:provider/provider.dart';

class ActorsImages extends StatelessWidget {
  const ActorsImages({super.key});
  @override
  Widget build(BuildContext context) {
    return Consumer<ActorsInfoProvider>(builder: (context, actorInfoProvider, child) {
      return actorInfoProvider.actorsImages.isNotEmpty
          ? ListView.builder(
              itemCount: actorInfoProvider.actorsImages.length,
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              itemBuilder: (BuildContext context, int index) {
                return ActorsImagesCard(
                  actorImage: actorInfoProvider.actorsImages[index].toString(),
                  voidCallback: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ImagePreviewScreen(
                          currentIndex: index,
                          actorId: actorInfoProvider.actorId,
                          actorNames: [actorInfoProvider.actorName],
                          actorsImages: actorInfoProvider.actorsImages,
                        ),
                      ),
                    );
                  },
                );
              })
          : Container(
              width: double.infinity,
              alignment: Alignment.center,
              child: Text(
                "No Actor Images",
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
    });
  }
}

class ActorsImagesCard extends StatefulWidget {
  const ActorsImagesCard({super.key, required this.actorImage, required this.voidCallback});

  final String actorImage;
  final VoidCallback voidCallback;

  @override
  State<ActorsImagesCard> createState() => _ActorsImagesCardState();
}

class _ActorsImagesCardState extends State<ActorsImagesCard> {
  final ValueNotifier<int> _retryCount = ValueNotifier(0);

  @override
  void dispose() {
    _retryCount.dispose();
    super.dispose();
  }

  Future<void> _retryImage() async {
    await NetworkImage(ApiConstants.movieImageBaseUrlw185 + widget.actorImage).evict();
    if (!mounted) return;
    _retryCount.value++;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: InkWell(
          onTap: widget.voidCallback,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5.0),
            child: SizedBox(
              width: getSimilarMoviesImageWidth(screenSize: screenWidth),
              height: getSimilarMoviesImageHeight(screenSize: screenWidth),
              child: ValueListenableBuilder<int>(
                valueListenable: _retryCount,
                builder: (context, retryCount, child) => Image.network(
                  ApiConstants.movieImageBaseUrlw185 + widget.actorImage,
                  key: ValueKey('${widget.actorImage}_$retryCount'),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => ImageRetryPlaceholder(
                    onRetry: _retryImage,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ImageRetryPlaceholder extends StatelessWidget {
  const ImageRetryPlaceholder({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.broken_image_outlined),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
