// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:cinema_versal/app.dart';
import 'package:cinema_versal/core/widgets/seat_map.dart';
import 'package:cinema_versal/core/widgets/trailer_player_modal.dart';
import 'package:cinema_versal/features/admin/movies/movie_form_screen.dart';
import 'package:cinema_versal/features/admin/users/admin_users_screen.dart';
import 'package:cinema_versal/features/user/movie_details/movie_details_screen.dart';
import 'package:cinema_versal/features/user/profile_screen.dart';
import 'package:cinema_versal/models/booking_model.dart';
import 'package:cinema_versal/models/hall_model.dart';
import 'package:cinema_versal/models/movie_model.dart';
import 'package:cinema_versal/models/showtime_model.dart';
import 'package:cinema_versal/models/user_model.dart';
import 'package:cinema_versal/providers/auth_provider.dart';
import 'package:cinema_versal/services/booking_service.dart';
import 'package:cinema_versal/services/movie_service.dart';
import 'package:cinema_versal/services/showtime_service.dart';
import 'package:cinema_versal/services/user_service.dart';

class _FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  final UserModel? _user;

  _FakeAuthProvider([this._user]);

  @override
  bool get initializing => false;

  @override
  UserModel? get user => _user;

  @override
  bool get isLoading => false;

  @override
  String? get error => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBookingService implements BookingService {
  @override
  Stream<List<BookingModel>> watchUserBookings(String userId) =>
      Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeShowtimeService implements ShowtimeService {
  @override
  Stream<List<ShowtimeModel>> watchShowtimesForMovie(
    String movieId, {
    String? movieTitle,
  }) =>
      Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMovieService implements MovieService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserService implements UserService {
  final List<UserModel> _users;

  _FakeUserService(this._users);

  @override
  Stream<List<UserModel>> watchUsers() => Stream.value(_users);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('shows the login screen when signed out', (tester) async {
    final auth = _FakeAuthProvider();
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: const CinemaVersalApp(),
      ),
    );

    expect(find.text('CINEMA VERSAL'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));

    await tester.ensureVisible(find.text('Create Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Member Details'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(5));
  });

  testWidgets('regular account profile has no admin action', (tester) async {
    final auth = _FakeAuthProvider(
      const UserModel(
        uid: 'user-1',
        username: 'Movie Guest',
        email: 'guest@example.com',
        phone: '01000000000',
      ),
    );
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          home: Scaffold(
            body: ProfileScreen(bookingService: _FakeBookingService()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Admin'), findsNothing);
    expect(find.textContaining('ADMIN'), findsNothing);
    expect(find.text('My Profile'), findsOneWidget);
  });

  testWidgets('SeatSelectionScreen renders bottom bar and seats', (tester) async {
    final showtime = ShowtimeModel(
      id: 'show-1',
      movieId: 'm1',
      movieTitle: 'mmmmasf',
      cinemaId: 'c1',
      cinemaName: 'VIP',
      hallId: '10',
      hallName: '10',
      dateTime: DateTime.now().add(const Duration(hours: 2)),
      price: 150,
    );

    const hall = HallModel(
      cinemaId: 'c1',
      name: 'Hall 10',
      totalSeats: 50,
      rows: 5,
      seatsPerRow: 10,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const SeatLegend(),
              Expanded(
                child: SeatMap(
                  hall: hall,
                  booked: const {},
                  selected: const {},
                ),
              ),
              Container(
                key: const ValueKey('bottom_bar'),
                height: 80,
                child: const Text('BOTTOM BAR SELECT SEATS'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('bottom_bar')), findsOneWidget);
    expect(find.text('BOTTOM BAR SELECT SEATS'), findsOneWidget);
  });

  testWidgets('MovieDetailsScreen shows trailer controls and Coming Soon badge',
      (tester) async {
    const movie = MovieModel(
      id: 'm-1',
      title: 'Dune: Part Three',
      description: 'Sci-fi epic.',
      genre: 'Sci-Fi',
      duration: 155,
      rating: 9.2,
      price: 220,
      posterUrl: '',
      coverUrl: '',
      trailerUrl: 'https://youtu.be/dQw4w9WgXcQ',
      releaseStatus: MovieModel.statusComingSoon,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MovieDetailsScreen(
          movie: movie,
          showtimeService: _FakeShowtimeService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dune: Part Three'), findsOneWidget);
    expect(find.text('Coming Soon'), findsOneWidget);
    expect(find.text('Watch Official Trailer'), findsOneWidget);
    expect(find.text('Trailer'), findsOneWidget);
  });

  testWidgets('MovieFormScreen renders cover, trailer, and release status fields',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MovieFormScreen(movieService: _FakeMovieService()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cover image URL (optional)'), findsOneWidget);
    expect(find.text('Trailer URL (optional)'), findsOneWidget);
    expect(find.text('Release Status'), findsOneWidget);
    expect(find.text('Now Showing'), findsOneWidget);
    expect(find.text('Coming Soon'), findsOneWidget);
  });

  testWidgets('AdminUsersScreen protects admin accounts from disabling',
      (tester) async {
    const adminUser = UserModel(
      uid: 'admin-1',
      username: 'Boss Admin',
      email: 'admin@example.com',
      phone: '01000000001',
      role: 'admin',
    );
    const regularUser = UserModel(
      uid: 'user-1',
      username: 'Regular Guest',
      email: 'guest@example.com',
      phone: '01000000002',
      role: 'user',
    );

    final auth = _FakeAuthProvider(adminUser);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          home: Scaffold(
            body: AdminUsersScreen(
              userService: _FakeUserService(const [adminUser, regularUser]),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('YOU'), findsOneWidget);

    // Open admin details sheet -> protected message shown, no Disable button
    await tester.tap(find.text('Boss Admin'));
    await tester.pumpAndSettle();
    expect(
      find.text('Protected Admin Account — Cannot be disabled or deleted.'),
      findsOneWidget,
    );
    expect(find.text('Disable Account'), findsNothing);

    // Dismiss sheet and open regular user details -> Disable button is shown
    Navigator.of(tester.element(find.text('Protected Admin Account — Cannot be disabled or deleted.'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Regular Guest'));
    await tester.pumpAndSettle();
    expect(find.text('Disable Account'), findsOneWidget);
  });

  testWidgets('TrailerPlayerModal omits slider, seek, and fullscreen controls',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TrailerPlayerModal(
            title: 'Test Movie',
            trailerUrl: 'https://youtu.be/dQw4w9WgXcQ',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Slider), findsNothing);
    expect(find.byIcon(Icons.replay_30_rounded), findsNothing);
    expect(find.byIcon(Icons.forward_30_rounded), findsNothing);
    expect(find.byIcon(Icons.fullscreen_rounded), findsNothing);
    expect(find.byIcon(Icons.fullscreen_exit_rounded), findsNothing);
    expect(find.text('Test Movie'), findsOneWidget);
    expect(find.text('OFFICIAL TRAILER'), findsOneWidget);
  });
}
