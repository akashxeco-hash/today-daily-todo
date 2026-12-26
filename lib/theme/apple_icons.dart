import 'package:cupertino_ui/cupertino_ui.dart';

/// Registry of 28 crisp SF-Symbol-equivalent icons for custom Reminders lists.
class AppleIconOption {
  const AppleIconOption({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;
}

class AppleIcons {
  const AppleIcons._();

  static const List<AppleIconOption> listIcons = [
    AppleIconOption(key: 'list', label: 'List', icon: CupertinoIcons.list_bullet),
    AppleIconOption(key: 'bookmark', label: 'Bookmark', icon: CupertinoIcons.bookmark_fill),
    AppleIconOption(key: 'pin', label: 'Pin', icon: CupertinoIcons.pin_fill),
    AppleIconOption(key: 'gift', label: 'Gift', icon: CupertinoIcons.gift_fill),
    AppleIconOption(key: 'cake', label: 'Celebration', icon: CupertinoIcons.sparkles),
    AppleIconOption(key: 'graduation', label: 'Study', icon: CupertinoIcons.book_solid),
    AppleIconOption(key: 'briefcase', label: 'Work', icon: CupertinoIcons.briefcase_fill),
    AppleIconOption(key: 'cart', label: 'Groceries', icon: CupertinoIcons.cart_fill),
    AppleIconOption(key: 'heart', label: 'Health', icon: CupertinoIcons.heart_fill),
    AppleIconOption(key: 'star', label: 'Star', icon: CupertinoIcons.star_fill),
    AppleIconOption(key: 'fitness', label: 'Fitness', icon: CupertinoIcons.flame_fill),
    AppleIconOption(key: 'book', label: 'Reading', icon: CupertinoIcons.doc_text_fill),
    AppleIconOption(key: 'home', label: 'Home', icon: CupertinoIcons.house_fill),
    AppleIconOption(key: 'plane', label: 'Travel', icon: CupertinoIcons.airplane),
    AppleIconOption(key: 'car', label: 'Errands', icon: CupertinoIcons.car_detailed),
    AppleIconOption(key: 'money', label: 'Finance', icon: CupertinoIcons.creditcard_fill),
    AppleIconOption(key: 'music', label: 'Music', icon: CupertinoIcons.music_note_2),
    AppleIconOption(key: 'camera', label: 'Media', icon: CupertinoIcons.camera_fill),
    AppleIconOption(key: 'game', label: 'Fun', icon: CupertinoIcons.gamecontroller_fill),
    AppleIconOption(key: 'phone', label: 'Calls', icon: CupertinoIcons.phone_fill),
    AppleIconOption(key: 'mail', label: 'Email', icon: CupertinoIcons.mail_solid),
    AppleIconOption(key: 'lightbulb', label: 'Ideas', icon: CupertinoIcons.lightbulb_fill),
    AppleIconOption(key: 'wrench', label: 'Projects', icon: CupertinoIcons.wrench_fill),
    AppleIconOption(key: 'leaf', label: 'Nature', icon: CupertinoIcons.leaf_arrow_circlepath),
    AppleIconOption(key: 'moon', label: 'Evening', icon: CupertinoIcons.moon_stars_fill),
    AppleIconOption(key: 'sun', label: 'Morning', icon: CupertinoIcons.sun_max_fill),
    AppleIconOption(key: 'bag', label: 'Shopping', icon: CupertinoIcons.bag_fill),
    AppleIconOption(key: 'person', label: 'Personal', icon: CupertinoIcons.person_fill),
  ];

  static IconData resolve(String key) {
    return listIcons
        .firstWhere(
          (item) => item.key == key,
          orElse: () => listIcons.first,
        )
        .icon;
  }
}
