# moviewebapp

A new Flutter project.

## Markdown editor frame

Open the editor using the floating action button on the Blogs screen.
The collapsible Blog Details panel collects category, title, cover image URL,
and summary separately from the Markdown body. The preview displays these details
above the body with sample author, reading time, and date. Verified users can
save private drafts to Appwrite with the Save draft button and reopen them from
the sidebar. Changes are not saved automatically; errors remain visible and can
be retried. Changes made while signed out stay in the editor until a verified
user signs in and saves them. If the account changes, unsaved edits remain
associated with their original account. When leaving or switching drafts, the
editor asks whether to save, discard, or cancel. Browser reloads or closing the
tab can still lose unsaved changes.
Concurrent changes are checked against the draft revision; copy unsaved edits
before leaving and reopening a draft if a conflict is reported.
The Markdown body and details are stored in the `blog_drafts` table. The Publish
action saves the draft and creates versioned JSON in Cloudflare R2, with private
publication metadata in `blog_posts`. Publishing requires the Worker and Appwrite
Function to be deployed and configured as described in
[the Worker setup](cloudflare/r2-upload-signer/README.md#blog-publishing).
The public blog reader uses the published-only metadata API and versioned R2
JSON, and displays the editor preview layout with the app's theme colors, a
light/dark toggle, and the published author and date. Its deployment requirements are in
[the Worker setup](cloudflare/r2-upload-signer/README.md#public-blog-reader).
It includes a scrollable monospace raw editor and live line/word counts and cursor
position. Counts reflect raw source:
words are whitespace-separated tokens, lines include empty/trailing lines, and
cursor positions are one-based (columns use Flutter's UTF-16 text offsets).
The formatting toolbar supports bold, italic, inline code, heading levels 1-6,
links, and images. It wraps selections or inserts editable templates at the
caret (or at the document end if there is no valid selection). Headings apply
to the current/selected lines. Link/image actions select the destination when
wrapping existing text; other templates select their placeholder text.
Heading formatting inserts markers directly next to the heading text (for
example, `#Heading`); the block parser accepts both this form and `# Heading`.
Formatting is disabled in Preview-only mode.
Editor state is managed by a package-free Dart stream BLoC with immutable state
and typed events; the frame only renders state and dispatches events.
The custom Markdown AST is defined in `markdown_ast.dart` using immutable block
and inline node types. `MarkdownBlockParser` converts headings, paragraphs,
blockquotes, lists, fenced code and diagrams, and standalone images into that
AST. Block parsing currently leaves inline content as raw text.
`MarkdownInlineParser` parses bold, italic, code spans, links, inline images,
and custom styled spans into inline AST nodes. The block parser applies it to
heading, paragraph, quote, and list content. `MarkdownPreview` renders the AST
with theme-aware text, nested lists and quotes, code blocks, and image fallbacks.
In the blog preview, HTTP and HTTPS links open in a new browser tab, with a
pointer cursor on hover. Other destinations are not opened; on non-web
platforms the preview reports that opening links requires a browser.
Unsplash `auto=format` image URLs are requested as JPEG for Flutter image-codec
compatibility.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://flutter.dev/docs/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://flutter.dev/docs/cookbook)

For help getting started with Flutter, view our
[online documentation](https://flutter.dev/docs), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
