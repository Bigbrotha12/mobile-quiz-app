# CCSE Prep

Flutter mobile app for Spanish citizenship exam study.

## Design System
Always read DESIGN.md before making any visual or UI decisions.
All font choices, colors, spacing, and aesthetic direction are defined there.
Do not deviate without explicit user approval.
In QA mode, flag any code that doesn't match DESIGN.md.

## Flutter SDK
Flutter is not installed locally. Use the podman container defined in
`../docker-compose.yaml` whenever you need to invoke the `flutter` binary.
Run commands via: `podman exec -w /workspace/ccse-prep flutter-dev flutter ...`
