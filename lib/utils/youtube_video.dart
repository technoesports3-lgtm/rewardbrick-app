String? youtubeVideoId(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
    return null;
  }

  final host = uri.host.toLowerCase();
  String? videoId;
  if (host == 'youtu.be') {
    videoId = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
  } else if (host == 'youtube.com' ||
      host == 'www.youtube.com' ||
      host == 'm.youtube.com' ||
      host == 'youtube-nocookie.com' ||
      host == 'www.youtube-nocookie.com') {
    if (uri.path == '/watch') {
      videoId = uri.queryParameters['v'];
    } else if (uri.pathSegments.length >= 2 &&
        (uri.pathSegments.first == 'embed' ||
            uri.pathSegments.first == 'shorts' ||
            uri.pathSegments.first == 'live')) {
      videoId = uri.pathSegments[1];
    }
  }

  return videoId != null && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(videoId)
      ? videoId
      : null;
}
