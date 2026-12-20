# Changelog

All notable changes to the Cityzens App project are documented in this file.

## [1.0.2+3] - 2026-12-20

### Added
- **Faculty Office Hours Appointment Scheduler (Sprint 10)**:
  - Relational SQLite schema and seeding for `faculty_members`, `office_hour_appointments`, and `office_hour_audit_log`.
  - Faculty availability weekday calendar with 15-minute consultation slot generation and transactional collision protection.
  - Consultation booking modal with inline agenda validation (minimum 10 characters) and required academic topic tag selection.
  - Full cancellation and rescheduling audit trail persisted in SQLite capturing previous/new slots, reasons, and timestamps.
  - 360dp landscape master-detail layout with independent scroll controllers, Dark/Light theme parity, and unique FAB `heroTag: 'fab_office_hours_book'`.
  - 10 new automated unit and widget tests covering slot intervals, conflict guards, rescheduling/cancellation audits, and landscape overflow safety.
- **Research Paper PDF Reader & Local Annotation Sync (Sprint 09)**:
  - Embedded multi-page course document viewer (`research_documents`) with zoom controls and SQLite reading progress bookmarking.
  - Inline paragraph highlights, sticky notes (`document_annotations`), and category filters resolved dynamically from the active color scheme.
  - Multi-select Markdown clipboard export and direct streaming synthesis bridge into the AI Academic Tutor.
  - Automated unit and widget test suite validating annotation CRUD, AI sync, and 800x360 landscape parity.

### Changed
- Updated Digital Campus ID Card quick-access shortcuts with Faculty Office Hours Scheduler and synced displayed version badge to `v1.0.2+3`.

## [1.0.1+2] - 2026-11-18

### Added
- **Academic Timetable & Conflict Resolver (Sprint 08)**:
  - SQLite persistence layer for class schedules with `timetable_slots` table.
  - Pairwise schedule interval overlap detector computing exact conflict durations.
  - Smart heuristic non-conflicting section recommendation algorithm.
  - One-tap section swapping to eliminate overlapping lecture hours.
  - Course enrollment toggle with real-time reactive schedule recalculation.
  - Interactive weekday selector (Mon-Fri) and search filter.
  - 360dp landscape master-detail architecture with independent scroll controllers.
  - Section detail inspection modal with room, instructor, and course metadata.
  - Automated unit and widget test suite covering all business logic and viewport safety.

## [1.0.0+1] - 2026-11-18

### Added
- Core Smart Campus Architecture:
  - Automated Attendance Ledger with QR scanning and cryptographically signed check-in.
  - Digital Library Records & Native Camera ISBN barcode scanner.
  - Smart Dining & Meal Plan Pre-ordering system.
  - AI Academic Companion & Syllabus Tutor with streaming response support.
  - Campus Shuttle & Transit Radar with live ETA tracking.
  - Smart Study Pod & Collaborative Room Booking.
  - Real-Time Campus Parking & EV Charging Radar.
  - Secure Offline-First Digital Student ID Card.
  - Exam Hall Pass with cryptographic HMAC validation and animated desk locator.
