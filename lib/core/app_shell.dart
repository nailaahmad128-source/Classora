import 'package:material_ui/material_ui.dart';

import '../features/home/home_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/classroom/classroom_screen.dart';
import '../features/profile/profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.supabaseConfigured = false});

  final bool supabaseConfigured;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;
  final pages = [
    HomeScreen(),
    ChatScreen(),
    ClassroomScreen(),
    ProfileScreen(backendConfigured: widget.supabaseConfigured),
  ];
  final labels = const ['Home', 'Messages', 'Classroom', 'Profile'];
  final icons = const [
    Icons.home_rounded,
    Icons.chat_bubble_outline,
    Icons.cast_for_education,
    Icons.person_outline,
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return Scaffold(
          body: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (v) => setState(() => index = v),
                  labelType: NavigationRailLabelType.all,
                  destinations: List.generate(
                    4,
                    (i) => NavigationRailDestination(
                      icon: Icon(icons[i]),
                      label: Text(labels[i]),
                    ),
                  ),
                ),
              Expanded(
                child: IndexedStack(index: index, children: pages),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: (v) => setState(() => index = v),
                  destinations: List.generate(
                    4,
                    (i) => NavigationDestination(
                      icon: Icon(icons[i]),
                      label: labels[i],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
