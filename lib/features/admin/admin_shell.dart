import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/placeholder_screen.dart';
import '../../providers/auth_provider.dart';
import 'movies/admin_movies_screen.dart';
import 'cinemas/admin_cinemas_screen.dart';
import 'showtimes/admin_showtimes_screen.dart';

class _AdminSection {
  final String title;
  final IconData icon;
  const _AdminSection(this.title, this.icon);
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  static const _sections = [
    _AdminSection('Movies', Icons.movie_outlined),
    _AdminSection('Cinemas', Icons.location_city_outlined),
    _AdminSection('Seats', Icons.event_seat_outlined),
    _AdminSection('Showtimes', Icons.schedule_outlined),
    _AdminSection('Bookings', Icons.confirmation_number_outlined),
    _AdminSection('Accounts', Icons.people_outline),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final section = _sections[_index];

    return Scaffold(
      appBar: AppBar(title: Text(section.title)),
      drawer: Drawer(
        backgroundColor: AppColors.surface,
        child: SafeArea(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                decoration: const BoxDecoration(color: AppColors.primary),
                currentAccountPicture: const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.admin_panel_settings,
                    color: AppColors.primary,
                  ),
                ),
                accountName: Text(user?.username ?? ''),
                accountEmail: Text(user?.email ?? ''),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = 0; i < _sections.length; i++)
                      ListTile(
                        leading: Icon(_sections[i].icon),
                        title: Text(_sections[i].title),
                        selected: i == _index,
                        selectedColor: AppColors.primary,
                        onTap: () {
                          setState(() => _index = i);
                          Navigator.pop(context); // close drawer
                        },
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () => context.read<AuthProvider>().logout(),
              ),
            ],
          ),
        ),
      ),
      body: _index == 0
          ? const AdminMoviesScreen()
          : _index == 1
          ? const AdminCinemasScreen()
          : _index ==
                3 // 👈 Showtimes هو رقم 3 في القائمة عندك
          ? const AdminShowtimesScreen()
          : PlaceholderScreen(
              title: '${section.title} Management',
              icon: section.icon,
            ),
    );
  }
}
