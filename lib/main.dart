import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'core/services/connectivity_service.dart';
import 'core/services/telemetry_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'data/repositories/attendance_repository.dart';
import 'data/repositories/library_repository.dart';
import 'data/repositories/campus_feed_repository.dart';
import 'data/repositories/scanner_repository.dart';
import 'data/repositories/transcript_repository.dart';
import 'data/repositories/exam_repository.dart';
import 'presentation/attendance/attendance_provider.dart';
import 'presentation/library/library_provider.dart';
import 'presentation/scanner/scanner_provider.dart';
import 'presentation/ai_tutor/ai_tutor_provider.dart';
import 'presentation/campus/campus_feed_provider.dart';
import 'presentation/gpa_calculator/gpa_calculator_provider.dart';
import 'presentation/exam/exam_provider.dart';
import 'presentation/study_room/study_room_provider.dart';
import 'data/repositories/study_room_repository.dart';
import 'presentation/flashcards/flashcard_provider.dart';
import 'data/repositories/flashcard_repository.dart';
import 'presentation/cafeteria/cafeteria_provider.dart';
import 'data/repositories/cafeteria_repository.dart';
import 'presentation/parking/parking_provider.dart';
import 'data/repositories/parking_repository.dart';
import 'presentation/timetable/timetable_provider.dart';
import 'data/repositories/timetable_repository.dart';
import 'presentation/research_reader/research_reader_provider.dart';
import 'data/repositories/research_reader_repository.dart';
import 'presentation/office_hours/office_hours_provider.dart';
import 'data/repositories/office_hours_repository.dart';
import 'presentation/splash/splash_view.dart';

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
      };

      SharedPreferences? prefs;
      try {
        prefs = await SharedPreferences.getInstance();
        await setupServiceLocator(testPrefs: prefs);
      } catch (_) {
        // Graceful local initialization fallback
      }

      runApp(CityzensApp(sharedPreferences: prefs));
    },
    (error, stack) {
      // Top-level unhandled exception guard
    },
  );
}

class CityzensApp extends StatelessWidget {
  final SharedPreferences? sharedPreferences;

  const CityzensApp({super.key, this.sharedPreferences});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(sharedPreferences),
        ),
        ChangeNotifierProvider<ConnectivityService>.value(
          value: sl<ConnectivityService>(),
        ),
        ChangeNotifierProvider<TelemetryService>.value(
          value: sl<TelemetryService>(),
        ),
        ChangeNotifierProvider<AttendanceProvider>(
          create: (_) =>
              AttendanceProvider(repository: sl<AttendanceRepository>()),
        ),
        ChangeNotifierProvider<LibraryProvider>(
          create: (_) => LibraryProvider(repository: sl<LibraryRepository>()),
        ),
        ChangeNotifierProvider<ScannerProvider>(
          create: (_) => ScannerProvider(repository: sl<ScannerRepository>()),
        ),
        ChangeNotifierProvider<AiTutorProvider>(
          create: (_) => AiTutorProvider(
            attendanceRepository: sl<AttendanceRepository>(),
            libraryRepository: sl<LibraryRepository>(),
          ),
        ),
        ChangeNotifierProvider<CampusFeedProvider>(
          create: (_) =>
              CampusFeedProvider(repository: sl<CampusFeedRepository>()),
        ),
        ChangeNotifierProvider<GpaCalculatorProvider>(
          create: (_) =>
              GpaCalculatorProvider(repository: sl<TranscriptRepository>()),
        ),
        ChangeNotifierProvider<ExamProvider>(
          create: (_) => ExamProvider(repository: sl<ExamRepository>()),
        ),
        ChangeNotifierProvider<StudyRoomProvider>(
          create: (_) =>
              StudyRoomProvider(repository: sl<StudyRoomRepository>()),
        ),
        ChangeNotifierProvider<FlashcardProvider>(
          create: (_) =>
              FlashcardProvider(repository: sl<FlashcardRepository>()),
        ),
        ChangeNotifierProvider<CafeteriaProvider>(
          create: (_) =>
              CafeteriaProvider(repository: sl<CafeteriaRepository>()),
        ),
        ChangeNotifierProvider<ParkingProvider>(
          create: (_) => ParkingProvider(repository: sl<ParkingRepository>()),
        ),
        ChangeNotifierProvider<TimetableProvider>(
          create: (_) =>
              TimetableProvider(repository: sl<TimetableRepository>()),
        ),
        ChangeNotifierProvider<ResearchReaderProvider>(
          create: (_) => ResearchReaderProvider(
            repository: sl<ResearchReaderRepository>(),
          ),
        ),
        ChangeNotifierProvider<OfficeHoursProvider>(
          create: (_) =>
              OfficeHoursProvider(repository: sl<OfficeHoursRepository>()),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Cityzens',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: themeProvider.themeMode,
            home: const SplashView(),
          );
        },
      ),
    );
  }
}
