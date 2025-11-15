# Data Model Audit

Last updated: **2025-11-15**.

This document captures the current alignment between the backend Prisma schema (see `schema.prisma`) and the offline WatermelonDB schema that powers the iOS client. It highlights what is already implemented locally and the remaining gaps that still need attention.

## Summary

| Prisma Model | Local Table | Status | Notes |
|--------------|-------------|--------|-------|
| `User` | `users` | ✅ | Added support for usernames, tier, Stripe metadata, push tokens, and `weight_unit`. |
| `Client` | `clients` | ✅ | Now stores `name`, `phone`, DOB, goal/health fields, emergency contacts, and soft-delete metadata. |
| `ClientMeasurement` | `client_measurements` | ✅ | New Watermelon model with weight/body-fat, notes and JSON metrics. |
| `ClientProgressPhoto` | `client_progress_photos` | ✅ | New Watermelon model storing local image paths plus captions. |
| `WorkoutProgram` | `workout_programs` | ✅ | Used for the Programs tab; templates can link to a program. |
| `WorkoutTemplate` | `workout_templates` | ✅ | Supports `program_id`, `order_index`, and soft delete timestamps. |
| `TemplateExercise` | `workout_template_exercises` | ✅ | Added `type`, target RIR, duration, and richer metadata. |
| `ClientExerciseLog` | `client_exercise_logs` | ✅ | Stores `client_id`, completion flags, superset metadata, and soft delete tracking. |
| `ExerciseSet` | `exercise_sets` | ✅ | Tracks `order_index`, set type, soft delete; compatible with the workout logging UI. |
| `Booking` | `bookings` | ✅ | No schema changes required this cycle. |
| `Package`, `ClientPackage`, `Assessment`, `AssessmentResult`, `Notification`, etc. | _(not yet modelled)_ | ⚠️ Missing | These entities are not required for the current app flows and remain TODOs for a future phase. |
| `Profile`, `Location`, `Service`, `Testimonial`, `TransformationPhoto`, `Benefit`, `ExternalLink`, `SocialLink` | _(not yet modelled)_ | ⚠️ Missing | Marketing/presentation data not used inside the native client yet. |

## Recent Changes

- **Schema Version** bumped to `2`, adding:
  - `workout_programs`, `client_progress_photos`, and `pending_operations`.
  - Expanded column sets for `users`, `clients`, `client_measurements`, `workout_templates`, `workout_template_exercises`, `client_exercise_logs`, and `exercise_sets`.
- **New Watermelon Models**: `ClientMeasurement`, `ClientProgressPhoto`, and `WorkoutProgram`.
- **Model Upgrades**: `Client`, `WorkoutTemplate`, `WorkoutTemplateExercise`, `ClientExerciseLog`, `ExerciseSet`, and `WorkoutSession` gained the fields required by the UI flows (and to match the backend schema).
- **UI Integrations**:
  - Client detail tabs are now wired to the Watermelon models for measurements and progress photos.
  - Add/edit forms now populate the new columns and trigger sync events.

## Remaining Gaps / Follow Ups

1. **Packages & Billing Models** – `Package`, `ClientPackage`, `Assessment`, `AssessmentResult`, and `Notification` schemas are still outstanding. Add Watermelon models only when the corresponding UI becomes active.
2. **Profile/Marketing Metadata** – The Prisma schema contains a large set of marketing entities. These will become relevant once the trainer profile surface ships.
3. **Unified Sync** – `pending_operations` now exists locally; once the backend exposes the `/api/sync` endpoints we can finalize the serialization contract (currently the queue stores JSON blobs).
4. **Backfill Migration** – Because schema version bumped to `2`, existing simulator data should be reset (or migrations written) before testing older builds.

Keeping this document updated whenever we touch either schema prevents drift and makes future state-machine synchronisation work significantly easier.

