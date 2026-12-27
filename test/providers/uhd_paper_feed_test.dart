import 'package:arclauncher/providers/uhd_paper_feed.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('theme normalization retains up to twenty distinct searches', () {
    final themes = UhdPaperFeed.topics.values.take(21).toList();
    expect(UhdPaperFeed.parseTopics(' , ${themes.first},${themes.join(',')} '),
        themes.take(20).toList());
  });

  test('the people filters exclude unknowns and honor explicit people cues', () {
    bool matches(String title, UhdPaperPeople filter, [String labels = '']) =>
        UhdPaperPost(Uri.parse('https://img.uhdpaper.com/wallpaper/123'), title,
            null, false, null, labels).matchesPeople(filter);

    expect(matches('Quiet Mountain Lake', UhdPaperPeople.withoutPeople), isTrue);
    expect(matches('Hiker at a Mountain Lake', UhdPaperPeople.withoutPeople), isFalse);
    expect(matches('Mountain at Sunset', UhdPaperPeople.withoutPeople, 'Portrait'), isFalse);
    expect(matches('Anime Forest', UhdPaperPeople.withoutPeople), isFalse);
    expect(matches('Untitled', UhdPaperPeople.withoutPeople), isFalse);
    expect(matches('Family at the Beach', UhdPaperPeople.withPeople), isTrue);
    expect(matches('Quiet beach', UhdPaperPeople.withPeople), isFalse);
    expect(matches('Untitled', UhdPaperPeople.any), isTrue);
  });

  test('SFW labels do not override adult and animated artwork signals', () {
    const feed = r'''
    {"feed":{"entry":[
      {"category":[{"term":"SFW"}],"title":{"$t":"Mountain lake"},
       "content":{"$t":"<img src='https://img.uhdpaper.com/wallpaper/1.jpg'>"}},
      {"category":[{"term":"SFW"}],"title":{"$t":"Sunset"},
       "content":{"$t":"<img src='https://img.uhdpaper.com/wallpaper/2.jpg' alt='Anime character'>"}},
      {"category":[{"term":"SFW"},{"term":"18+"}],"title":{"$t":"Moonlight"},
       "content":{"$t":"<img src='https://img.uhdpaper.com/wallpaper/3.jpg'>"}},
      {"category":[{"term":"SFW"},{"term":"nsfw"}],"title":{"$t":"Forest"},
       "content":{"$t":"<img src='https://img.uhdpaper.com/wallpaper/4.jpg'>"}}
    ]}}
    ''';
    expect(UhdPaperFeed.parse(feed).map((post) => post.title), ['Mountain lake']);
  });
}
