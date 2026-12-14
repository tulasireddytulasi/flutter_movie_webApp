class R2Config {
  static const signerUrl = 'https://r2-upload-signer.thefridaymovies.workers.dev';
  static const publicBaseUrl = 'https://cdn.thefridaymovies.com';
  static const folder = 'celebs/';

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
