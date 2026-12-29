import 'package:flutter_test/flutter_test.dart';
import 'package:rewardbrick_app/utils/youtube_video.dart';

void main() {
  test('extracts IDs from supported YouTube video links', () {
    expect(
      youtubeVideoId('https://www.youtube.com/watch?v=AbCdEf123_-'),
      'AbCdEf123_-',
    );
    expect(
        youtubeVideoId('https://youtu.be/AbCdEf123_-?si=share'), 'AbCdEf123_-');
    expect(
      youtubeVideoId('https://youtube.com/shorts/AbCdEf123_-'),
      'AbCdEf123_-',
    );
  });

  test('rejects non-YouTube and malformed video links', () {
    expect(youtubeVideoId('https://example.com/watch?v=AbCdEf123_-'), isNull);
    expect(youtubeVideoId('http://youtu.be/AbCdEf123_-'), isNull);
    expect(youtubeVideoId('https://youtube.com/watch?v=short'), isNull);
  });
}
