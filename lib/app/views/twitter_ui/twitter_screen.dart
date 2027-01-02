import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/repository/json_objects/x_post_json.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'widgets/post_card_widget.dart';

// Assuming jsonString is your raw JSON string data:
final List<PostModel> mockPosts = XPostJson.marvelMovies.map((item) => PostModel.fromJson(item)).toList();

class TwitterFeedScreen extends StatefulWidget {
  const TwitterFeedScreen({super.key});

  @override
  State<TwitterFeedScreen> createState() => _TwitterFeedScreenState();
}

class _TwitterFeedScreenState extends State<TwitterFeedScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFF000000), // True Pure Black
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView.separated(
              itemCount: mockPosts.length,
              separatorBuilder: (context, index) =>
                  const Divider(color: Color(0xFF2F3336), height: 1.0, thickness: 1.0),
              itemBuilder: (context, index) {
                return PostCardWidget(post: mockPosts[index]);
              },
            ),
          ),
        ),
      ),
    );
  }
}
