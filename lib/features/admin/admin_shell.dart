import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import 'bookings/admin_bookings_screen.dart';
import 'cinemas/admin_cinemas_screen.dart';
import 'movies/admin_movies_screen.dart';
import 'seats/admin_seats_screen.dart';
import 'showtimes/admin_showtimes_screen.dart';
import 'users/admin_users_screen.dart';

class _AdminSection {
  final String title;
  final IconData icon;
  final String subtitle;
  const _AdminSection(this.title, this.icon, this.subtitle);
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  static const _sections = [
    _AdminSection(
      'Movies',
      Icons.movie_filter_outlined,
      'Catalogue & Premieres',
    ),
    _AdminSection('Cinemas', Icons.location_city_outlined, 'Branches & Halls'),
    _AdminSection(
      'Seats',
      Icons.event_seat_outlined,
      'Hall Capacities & Seat Maps',
    ),
    _AdminSection('Showtimes', Icons.schedule_outlined, 'Timings & Pricing'),
    _AdminSection(
      'Bookings',
      Icons.confirmation_number_outlined,
      'Guest Tickets & Validator',
    ),
    _AdminSection(
      'Accounts',
      Icons.manage_accounts_outlined,
      'User Accounts & Access',
    ),
  ];

  Widget _buildBody() {
    switch (_index) {
      case 0:
        return const AdminMoviesScreen();
      case 1:
        return const AdminCinemasScreen();
      case 2:
        return const AdminSeatsScreen();
      case 3:
        return const AdminShowtimesScreen();
      case 4:
        return const AdminBookingsScreen();
      case 5:
        return const AdminUsersScreen();
      default:
        return const AdminMoviesScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final section = _sections[_index];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              section.title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            Text(
              section.subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield, size: 14, color: AppColors.gold),
                SizedBox(width: 4),
                Text(
                  'ADMIN',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: AppColors.surface,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2B1822), Color(0xFF14121A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border(bottom: BorderSide(color: AppColors.outline)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.gold, AppColors.primary],
                        ),
                      ),
                      child: const CircleAvatar(
                        radius: 26,
                        backgroundColor: AppColors.background,
                        child: Icon(
                          Icons.admin_panel_settings,
                          color: AppColors.gold,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.username ?? 'Admin',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _sections.length,
                  itemBuilder: (context, i) {
                    final item = _sections[i];
                    final isSelected = i == _index;
                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      child: Material(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: isSelected
                              ? BorderSide(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.4,
                                  ),
                                )
                              : BorderSide.none,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: Icon(
                            item.icon,
                            color: isSelected
                                ? AppColors.gold
                                : AppColors.textSecondary,
                          ),
                          title: Text(
                            item.title,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isSelected
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          subtitle: Text(
                            item.subtitle,
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected
                                  ? AppColors.gold.withValues(alpha: 0.8)
                                  : AppColors.textSecondary.withValues(
                                      alpha: 0.7,
                                    ),
                            ),
                          ),
                          onTap: () {
                            setState(() => _index = i);
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: const Text(
                    'Logout',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () => context.read<AuthProvider>().logout(),
                ),
              ),
            ],
          ),
        ),
      ),
      body: _buildBody(),
    );
  }
}
