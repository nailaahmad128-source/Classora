import 'package:material_ui/material_ui.dart';

enum AppSection {
  home,
  messages,
  classroom,
  library,
  profile,
}

extension AppSectionDetails on AppSection {
  String get label => switch (this) {
        AppSection.home => 'Home',
        AppSection.messages => 'Messages',
        AppSection.classroom => 'Classroom',
        AppSection.library => 'Library',
        AppSection.profile => 'Profile',
      };

  IconData get icon => switch (this) {
        AppSection.home => Icons.home_outlined,
        AppSection.messages => Icons.chat_bubble_outline,
        AppSection.classroom => Icons.cast_for_education_outlined,
        AppSection.library => Icons.local_library_outlined,
        AppSection.profile => Icons.person_outline,
      };

  IconData get selectedIcon => switch (this) {
        AppSection.home => Icons.home_rounded,
        AppSection.messages => Icons.chat_bubble_rounded,
        AppSection.classroom => Icons.cast_for_education_rounded,
        AppSection.library => Icons.local_library_rounded,
        AppSection.profile => Icons.person_rounded,
      };
}
