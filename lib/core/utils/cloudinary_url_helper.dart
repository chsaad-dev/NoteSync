/// Returns a Cloudinary delivery URL with `f_auto,q_auto,w_<width>` transforms
/// applied at display time. Non-Cloudinary, non-image, or already-optimized
/// URLs are returned unchanged.
String optimizeCloudinaryUrl(String url, {int width = 1200}) {
  if (!url.contains('res.cloudinary.com') || !url.contains('/image/upload/')) {
    return url;
  }
  if (url.contains('/upload/f_auto')) return url;
  return url.replaceFirst(
    '/image/upload/',
    '/image/upload/f_auto,q_auto,w_$width/',
  );
}
