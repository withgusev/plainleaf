# Contributing to Plainleaf

For bug reports, include your macOS version, steps to reproduce, and the expected and actual behavior. A small Markdown sample helps with rendering issues. Remove private text and local paths before sharing.

For a new feature, check the [roadmap](docs/ROADMAP.md) and open an issue to discuss the workflow before making substantial changes.

## Pull requests

1. Follow the [build instructions](README.md#build-from-source). Keep the change focused and preserve the original Markdown and unsaved edits.
2. Add regression tests for changed behavior. Run `./scripts/build.sh` and `./scripts/test.sh`.
3. Update the [changelog](docs/CHANGELOG.md) and relevant documentation.
4. Describe what changed, how you tested it, and any checks you could not run. For interface changes, include a screenshot using sample content.
