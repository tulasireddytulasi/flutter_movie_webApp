import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/responses/appwrite_blog_drafts.dart';
import 'package:moviewebapp/app/core/responses/appwrite_blog_publisher.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/views/auth_screen/email_login_dialog.dart';
import 'package:moviewebapp/app/views/md_editor/md_editor.dart';
import 'package:provider/provider.dart';

class BlogDraftEditor extends StatelessWidget {
  const BlogDraftEditor({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSession>();
    final session = auth.state;
    final user = session.hasError ? null : session.data;
    final verified =
        session.connectionState == ConnectionState.done &&
        user != null &&
        (user.emailVerification || user.phoneVerification);
    final message = session.hasError
        ? 'Could not verify the session. Retry from your account.'
        : session.connectionState != ConnectionState.done
        ? 'Checking your session...'
        : user != null && !verified
        ? 'Verify your email or phone to save drafts.'
        : null;
    return MdEditor(
      draftRepository: AppwriteBlogDrafts(TablesDB(auth.client)),
      publisher: AppwriteBlogPublisher(Functions(auth.client)),
      userId: user?.$id,
      canSaveDrafts: verified,
      accessMessage: message,
      onSignIn:
          user == null &&
              !session.hasError &&
              session.connectionState == ConnectionState.done
          ? () async {
              await showMovieLoginDialog(context);
            }
          : null,
    );
  }
}
