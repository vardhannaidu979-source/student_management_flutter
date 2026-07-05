# Student Management Application - Tasks

## Phase 1: Project Setup & Authentication
- [x] Set up state management and routing (e.g., Provider/Riverpod/Bloc, GoRouter).
- [x] Create auth services using Firebase Auth.
- [x] Implement Sign Up UI (with Password Strength Meter and custom Email Validation).
- [x] Implement Log In UI.
- [x] Implement Password Reset flow.
- [x] Add human-readable Firebase error mapping.
- [x] Implement Session persistence and Logout functionality.

## Phase 2: Core Data Models & Services
- [x] Define `Section` model.
- [x] Define `Student` model.
- [x] Define `AttendanceRecord` model.
- [x] Define `MarksRecord` model.
- [ ] Setup Firestore services for all models (CRUD operations).

## Phase 3: Section Management
- [x] Create Section Model & Firestore integration.
- [x] Section List UI (Dashboard equivalent).
- [x] Export options for Section (CSV Roster implemented).

## Phase 4: Bulk Excel Import (Students)
- [x] Add dependencies for Excel/CSV parsing (`excel`, `csv`, `file_picker` replaced with `file_selector`).
- [x] Step 1: File Upload (Bottom sheet).
- [x] Step 2: Header Detection.
- [x] Step 3: Column Mapping.
- [x] Step 4: Preview & Validate (De-duplication logic based on normalized roll no).
- [x] Step 5: Commit and summary report (Export skipped rows).

## Phase 5: Daily Attendance
- [ ] Attendance Entry UI (Grid/list, default all present, single-tap unselect).
- [ ] Sticky save button with running counter.
- [ ] Implement locking rule (max 2 saves: initial + 1 correction) and warning dialog.
- [ ] Read-only view for locked attendance.

## Phase 6: Marks Entry
- [x] Marks Record Model (Supports multiple assessment labels per section).
- [x] Dynamic Test CRUD and global Test Selection via dropdown.
- [x] Marks Entry UI (Grid/list, numeric keyboard, decimal support).
- [x] Bounds checking against configurable maximum marks.
- [x] Update Marks logic (audit trail `updatedAt`).

## Phase 7: Student Profile
- [x] Student Profile Screen (Details, attendance calendar/list, marks trend/history with fl_chart).
- [x] Export Individual Student Report (PDF/Excel).

## Phase 8: Strict Validation Implementation
- [x] Implement Name validation (min 3 chars, vowels, blocklist).
- [x] Implement Roll Number validation (6-15 chars, alphanumeric).
- [x] Implement Indian Phone Number validation (10 digits, starting with 6-9).

## Phase 9: UI/UX & Polish
- [ ] Verify bottom sheets are used everywhere instead of dialogs.
- [ ] Verify no horizontal scrolling exists (fully responsive wrapping).
- [ ] Ensure professional tone in all copy.
- [ ] Accessibility & Contrast checks.
