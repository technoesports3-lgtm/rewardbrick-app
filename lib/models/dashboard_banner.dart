class DashboardBanner {
  final int id;
  final String title;
  final String subtitle;
  final String iconName;
  final String accentColor;
  final String imageUrl;
  final String targetUrl;

  const DashboardBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconName,
    required this.accentColor,
    required this.imageUrl,
    required this.targetUrl,
  });

  factory DashboardBanner.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = (json['title'] ?? '').toString();
    final subtitle = (json['subtitle'] ?? '').toString();
    final iconName = (json['icon_name'] ?? 'star').toString();
    final rawAccent = (json['accent_color'] ?? '#4F46E5').toString();
    final accentColor = RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(rawAccent)
        ? rawAccent
        : '#4F46E5';
    final imageUrl = (json['image_url'] ?? '').toString();
    final targetUrl = (json['target_url'] ?? '').toString();
    if (id is! int && id is! num) {
      throw const FormatException('Invalid dashboard card.');
    }
    return DashboardBanner(
      id: id.toInt(),
      title: title,
      subtitle: subtitle,
      iconName: iconName,
      accentColor: accentColor,
      imageUrl: imageUrl,
      targetUrl: targetUrl,
    );
  }
}
