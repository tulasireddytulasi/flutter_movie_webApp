import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/repository/json_objects/x_post_json.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/manifest_header.dart';
import 'package:moviewebapp/app/views/twitter_ui/widgets/transmission_card.dart';

final List<PostModel> _posts =
    XPostJson.marvelMovies.map((item) => PostModel.fromJson(item)).toList();

/// Sci-fi minimal take on the movie feed: posts rendered as numbered
/// "transmission log" entries in a single editorial column.
class SciFiFeedScreen extends StatelessWidget {
  const SciFiFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              itemCount: _posts.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: ManifestHeader(
                      title: 'MOVIE FEED',
                      loadedCount: _posts.length,
                      countLabel: 'TRANSMISSIONS LOGGED',
                    ),
                  );
                }
                return TransmissionCard(
                  post: _posts[index - 1],
                  index: index - 1,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
