import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/routing/detail_navigation.dart';
import 'package:moviewebapp/app/core/utils/assets_path.dart';
import 'package:moviewebapp/app/core/utils/constants/constants.dart';

class BlogViewScreen extends StatelessWidget {
  const BlogViewScreen({
    super.key,
    this.heading1 = BlogConstants.doctorStrange,
    this.blogSubHeading1 = BlogConstants.doctorStrangeSubTitle,
    this.heading2 = BlogConstants.doctorStrangeTitle2,
    this.blogSubHeading2 = BlogConstants.doctorStrangePara1,
    this.createdDate = 'Nov 21, 2023',
    this.blogReadTime = '10 Mins read',
    this.authorName = 'MARVEL',
    this.poster1 = doctorStrange3BlogPoster,
    this.poster2 = doctorStrange4BlogPoster,
    this.mainContent = BlogConstants.doctorStrangeMainContent,
    this.heading3 = BlogConstants.doctorStrangeSubTitle2,
    this.blogSubHeading3 = BlogConstants.doctorStrangePara2,
  });

  final String heading1;
  final String heading2;
  final String blogSubHeading1;
  final String blogSubHeading2;
  final String createdDate;
  final String blogReadTime;
  final String authorName;
  final String poster1;
  final String poster2;
  final String mainContent;
  final String heading3;
  final String blogSubHeading3;

  Widget _buildPoster(BuildContext context, String assetPath) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.sizeOf(context).height * 0.5).clamp(
            200.0,
            400.0,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            assetPath,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const SizedBox(
              height: 120,
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Blog",
          style: Theme.of(context).appBarTheme.titleTextStyle,
        ),
        leading: InkWell(
          onTap: () {
            handleDetailClose(context, fallbackRoute: '/blogs');
          },
          child: Container(
            padding: const EdgeInsets.all(2),
            margin: const EdgeInsets.all(10),
            child: const Icon(Icons.arrow_back),
          ),
        ),
        actions: [
          if (context.canPop())
            IconButton(
              tooltip: 'Close blog',
              onPressed: () =>
                  handleDetailClose(context, fallbackRoute: '/blogs'),
              icon: const Icon(Icons.close),
            ),
          InkWell(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.all(2),
              margin: const EdgeInsets.only(top: 10, bottom: 10, right: 2),
              child: const Icon(Icons.heart_broken),
            ),
          ),
          Container(
            alignment: Alignment.center,
            child: Text("1.2K", style: Theme.of(context).textTheme.bodySmall),
          ),
          InkWell(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.all(2),
              margin: const EdgeInsets.all(10),
              child: const Icon(Icons.share),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            width: double.infinity,
            alignment: Alignment.center,
            child: Container(
              margin: const EdgeInsets.all(10),
              alignment: Alignment.center,
              width: screenWidth >= 750 ? 800 : double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        const TextSpan(text: "Nov 21, 2023"),
                        TextSpan(
                          text: "  .  ",
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const TextSpan(text: "10 Mins read"),
                      ],
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    BlogConstants.doctorStrange,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    BlogConstants.doctorStrangeSubTitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "BY MARVEL",
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 20),
                  _buildPoster(context, poster1),
                  const SizedBox(height: 20),
                  Text(
                    BlogConstants.doctorStrangeMainContent,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    BlogConstants.doctorStrangeTitle2,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    BlogConstants.doctorStrangePara1,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 20),
                  _buildPoster(context, poster2),
                  Container(
                    margin: const EdgeInsets.only(top: 20),
                    child: Text(
                      BlogConstants.doctorStrangeSubTitle2,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(top: 20),
                    child: Text(
                      BlogConstants.doctorStrangePara2,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
