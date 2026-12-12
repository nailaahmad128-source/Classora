import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_section.dart';
import '../../classroom/presentation/classroom_screen.dart';
import '../../library/presentation/library_screen.dart';
import '../../messages/presentation/messages_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import 'home_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppSection _section = AppSection.home;

  static const List<Widget> _pages = [
    HomeScreen(),
    MessagesScreen(),
    ClassroomScreen(),
    LibraryScreen(),
    ProfileScreen(),
  ];

  void _selectSection(AppSection section) {
    setState(() => _section = section);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 800;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _section.index,
                  onDestinationSelected: (index) {
                    _selectSection(AppSection.values[index]);
                  },
                  labelType: NavigationRailLabelType.all,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: _BrandMark(compact: true),
                  ),
                  destinations: AppSection.values
                      .map(
                        (section) => NavigationRailDestination(
                          icon: Icon(section.icon),
                          selectedIcon: Icon(section.selectedIcon),
                          label: Text(section.label),
                        ),
                      )
                      .toList(growable: false),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _pages[_section.index]),
              ],
            ),
          );
        }

        return Scaffold(
          body: _pages[_section.index],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _section.index,
            onDestinationSelected: (index) {
              _selectSection(AppSection.values[index]);
            },
            destinations: AppSection.values
                .map(
                  (section) => NavigationDestination(
                    icon: Icon(section.icon),
                    selectedIcon: Icon(section.selectedIcon),
                    label: section.label,
                  ),
                )
                .toList(growable: false),
          ),
        );
      },
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.school_rounded,
            color: Colors.white,
          ),
        ),
        if (!compact) ...[
          const SizedBox(width: 10),
          Text(
            'Classora',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ],
    );
  }
}
