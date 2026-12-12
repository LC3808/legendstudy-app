# Local synthetic Flutter + SQL review

Production authority/status remains the existing official Wiki. These tools never accept a remote database connection and never initialize production Supabase, analytics, AI, subscriptions, or credits.

1. `python3 tool/internal_lab_review/server.py --port 8765` starts a disposable PostgreSQL 17 cluster (Homebrew) and a loopback HTTP adapter. It loads only the synthetic auth fixture and executable grade candidate. Leave the process running; Ctrl-C stops PostgreSQL and erases review data.
2. With the repository's Flutter 3.47 SDK: `flutter build web --target lib/internal_lab_preview.dart --dart-define=INTERNAL_LAB_REVIEW_SERVER=http://127.0.0.1:8765 --no-web-resources-cdn`.
3. `python3 -m http.server 9080 --bind 127.0.0.1 --directory build/web`, then open `http://127.0.0.1:9080`. Enter invented scores only. Reloading the browser retains the server's current fixture data until the review server stops.
4. Native Android offline review: `ORG_GRADLE_PROJECT_internalLabPreview=true flutter build apk --debug --target lib/internal_lab_preview.dart`. Package is `com.legendstudy.app.internallabqa`; it starts empty with explicit synthetic/ephemeral labels. It uses memory, not server persistence. No production fallback selects it. Android emulator SQL mode can explicitly set the server to `http://10.0.2.2:8765`; device network configuration/installation is not performed by this task.

The server adapter accepts only the four implemented RPCs, canonical UUID parameters and a fixed fixture owner; it is **not** a substitute for Supabase JWT/account lifecycle. The public fixture marker is not a secret. External browser Origins are denied. Requests are not logged. Production `SupabaseGradeRepository` uses authenticated Supabase RPC and sticky account-change invalidation; deployment remains separately gated.

Tests: `python3 -m unittest discover -s tool/internal_lab_review -p test_server.py -v` creates its own temporary cluster. `flutter test test/internal_grade_rpc_integration_test.dart --dart-define=INTERNAL_LAB_REVIEW_SERVER=http://127.0.0.1:8765` executes the Dart transport against an already running isolated server. It removes its generated course IDs afterward. The normal suite skips this one external-fixture test explicitly; no silent fake HTTP success is used.
