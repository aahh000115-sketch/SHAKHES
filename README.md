# SHAKHES v0.1 – Developer Starter Pack

## Contents
- `schema.sql`: PostgreSQL schema and conservative seed data.
- `openapi.yaml`: initial REST API contract.
- `test_cases.json`: first diagnostic acceptance cases.

## Setup
1. Create a PostgreSQL database.
2. Run `schema.sql` using a migration tool (recommended: Prisma Migrate, TypeORM migrations, or Flyway).
3. Import `openapi.yaml` into Swagger Editor or the NestJS Swagger module.
4. Implement API endpoints only after authentication, authorization, validation, logging, and rate limiting are configured.
5. Run the diagnostic test cases against a deterministic rules engine before connecting a generative AI model.

## Important technical safeguards
- The seeded Avalon configuration is marked `verified = false`. Confirm exact Saudi-market configuration using VIN and licensed OEM documentation.
- P0335 is represented with a conservative generic description. Toyota-specific diagnostic steps, connector pins, waveform thresholds, torque values, and test conditions must come from verified OEM service information.
- Never infer a failed component from a DTC alone.
- Keep DTC, symptoms, measurements, and confirmed repair outcomes as separate records.
- Do not use an LLM-generated confidence percentage as a calibrated probability. The current API uses qualitative confidence bands.
- Severe mechanical knocking, an oil pressure warning while running, overheating, or unsafe braking/SRS conditions must trigger safety guidance and professional inspection.
- Secure OEM manuals and wiring diagrams only under appropriate licenses. Store source references and licensing status in `knowledge_sources`.

## Recommended implementation sequence
1. Migrations and vehicle catalog.
2. DTC ingestion and session observations.
3. Deterministic safety rules.
4. Candidate ranking using evidence and test results.
5. Report generation.
6. Add AI language generation as a presentation layer, constrained by structured diagnostic results.
7. Add image/audio analysis.
8. Add OBD adapter integration after hardware compatibility testing on iOS and Android.

## API conventions
- JSON request and response bodies.
- UTC timestamps.
- UUID identifiers.
- Bearer JWT authentication.
- Validate VIN length and format without assuming every VIN market uses the same rules.
- Use idempotency keys for device uploads and repeated diagnostic submissions.
