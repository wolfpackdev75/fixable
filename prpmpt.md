You are a senior Flutter/Dart engineer. Build a complete, production-quality, cross-platform app called "GreenFix" that lets residents report broken public infrastructure and track the repair progress.

## 1. Purpose
Residents report issues such as potholes, cracked roads, damaged sidewalks, broken or collapsed walls, broken streetlights, drainage problems, and similar. After submitting, they can follow the repair in real time through a progress bar from 0 to 100%.

## 2. Tech stack
- Language/framework: Dart with the latest stable Flutter, one codebase.
- Target platforms: Android, iOS, Web, Windows, macOS, Linux. Use only packages that work on every platform, or add graceful fallbacks (e.g. file picker instead of camera on desktop).
- State management: Riverpod (or Bloc, pick one and use it consistently).
- Navigation: go_router.
- Backend: Firebase (Auth, Cloud Firestore, Cloud Storage, Cloud Messaging). Keep all backend access behind repository interfaces so it can be swapped later.
- Maps/location: flutter_map with OpenStreetMap tiles (no API key needed) and geolocator.
- Architecture: clean architecture (presentation / domain / data), feature-first folder structure.

## 3. Core features

### Resident features
1. Sign up / log in (email + password, Google sign-in, and anonymous guest browsing).
2. Report an issue:
   - Choose a category (pothole, road damage, sidewalk, wall, streetlight, drainage, other).
   - Add a title and description.
   - Attach 1-5 photos (camera or gallery).
   - Auto-detect location via GPS, with the option to drop or adjust a pin on the map or type an address.
   - Pick a severity (low / medium / high).
   - Submit, then show a confirmation screen with a unique report ID.
3. Track reports:
   - "My Reports" list showing each report's status chip and progress bar.
   - Report detail screen with a large progress bar (0-100%), a status timeline, photos, a map pin, and official updates/comments.
   - Push notification whenever progress or status changes.
4. Community map: view nearby reports on a map and upvote ("I see this too") to avoid duplicates. Warn the user if a similar report exists within 50 m.

### Progress tracking (key feature)
- Every report has an integer `progress` from 0 to 100.
- Status is derived from progress and stored with timestamped history:
  - 0 = Submitted
  - 1-24 = Under review / Assigned
  - 25-99 = In progress
  - 100 = Completed
- Show it as an animated progress bar with the percentage label. The bar animates smoothly to new values and changes shade of green as it advances.
- Keep a `progressHistory` list (value, note, timestamp, updatedBy) displayed as a timeline.
- Use real-time Firestore listeners so residents see updates live.

### Admin/authority features (role-based, via Firebase custom claims)
- Dashboard listing all reports with filters (status, category, severity, date, area).
- Update progress with a slider (0-100), add a note, and optionally attach "after" photos.
- Assign a report to a team or worker, and mark reports as duplicate or rejected with a reason.
- Basic stats: total reports, average resolution time, completed this month.

## 4. UI/UX design: minimalist and green
- Concept: calm, clean, nature-inspired, like a well-kept park.
- Palette (Material 3, built from a seed color):
  - Primary: deep forest green (#2E7D32)
  - Secondary: fresh leaf green (#66BB6A)
  - Accent: soft mint (#E8F5E9)
  - Background: off-white (#F8FAF7); dark mode uses deep green-black (#0F1A12)
  - Text: charcoal (#1F2A24)
- Typography: one clean sans-serif (e.g. Inter or Nunito) with a limited type scale.
- Layout: generous white space, rounded corners (16-24 px), soft shadows or none, thin line icons, no clutter. One primary action per screen.
- Subtle botanical touches: leaf motifs on the empty states, onboarding, and the completion celebration (a gentle "growing sprout" animation when a report hits 100%). Keep it tasteful and never decorative overload.
- Responsive and adaptive: bottom navigation on phones, a navigation rail or sidebar on tablets and desktop, max content width on web.
- Light and dark themes, plus accessibility: WCAG AA contrast, large tap targets, semantic labels for screen readers, scalable text, and reduced-motion support.
- Localization-ready (use intl / ARB files), with English as the default.

## 5. Data model (Firestore)
- users/{uid}: name, email, role (resident | admin), createdAt
- reports/{reportId}: title, description, category, severity, location (GeoPoint + address), photoUrls[], status, progress (int 0-100), progressHistory[], upvotes, reporterId, assignedTo, createdAt, updatedAt
- Write Firestore security rules so that residents can only create reports and edit their own while pending, only admins can change progress/status, and the photo size and type are validated.

## 6. Quality requirements
- Null-safe, lint-clean (flutter_lints), and well-commented Dart.
- Offline support: queue report submissions when offline and sync when back online.
- Handle loading, empty, and error states on every screen.
- Image compression before upload.
- Unit tests for domain logic (progress to status mapping), widget tests for the progress bar and report form, and at least one integration test for the submit-report flow.
- Environment/config kept out of source control, with a setup guide for Firebase.

## 7. Deliverables
1. Full project structure with all source files.
2. pubspec.yaml with pinned, compatible dependencies.
3. Firestore and Storage security rules.
4. README with setup, Firebase configuration, run/build commands for every platform, and screenshots placeholders.
5. A short list of suggested future improvements (AI duplicate detection, categories via image classification, multi-language support).

Work step by step: first propose the architecture and folder structure, then implement the data layer, the report submission flow, the progress tracking UI, the admin tools, and finally theming and polish. 