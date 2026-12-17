class SocialLink {
  final int id;
  final String title;
  final String imageUrl;
  final String linkUrl;

  const SocialLink({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.linkUrl,
  });

  factory SocialLink.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final imageUrl = json['image_url'] ?? '';
    final linkUrl = json['link_url'];
    if ((id is! int && id is! num) ||
        title is! String ||
        imageUrl is! String ||
        linkUrl is! String ||
        Uri.tryParse(linkUrl)?.scheme != 'https') {
      throw const FormatException('Invalid social link.');
    }
    return SocialLink(
      id: (id as num).toInt(),
      title: title,
      imageUrl: imageUrl,
      linkUrl: linkUrl,
    );
  }
}
