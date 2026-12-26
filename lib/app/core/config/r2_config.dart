class R2Config {
  static const signerUrl = 'https://r2-upload-signer.thefridaymovies.workers.dev';
  static const publicBaseUrl = 'https://cdn.thefridaymovies.com';
  static const folder = 'celebs/';
  static const postersFolder = 'posters/';

  /// Rewrites a CDN image URL so Cloudflare serves a resized variant
  /// instead of the full-resolution file. URLs not on our CDN are
  /// returned unchanged. Aspect ratio is preserved (fit=scale-down).
  static String sizedImageUrl(String url, {required int width}) {
    const prefix = '$publicBaseUrl/';
    if (!url.startsWith(prefix)) return url;
    return '$publicBaseUrl/cdn-cgi/image/'
        'width=$width,fit=scale-down,quality=85,format=auto/'
        '${url.substring(prefix.length)}';
  }

  // Must match the limits enforced by the Worker.
  static const maxImageBytes = 20 * 1024 * 1024;
  static const maxVideoBytes = 200 * 1024 * 1024;
  static const allowedTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/gif',
    'image/heic',
    'image/heif',
    'video/mp4',
    'video/quicktime',
    'video/webm',
  };
}
