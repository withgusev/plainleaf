# Product requirements

Plainleaf is a free MIT-licensed native Markdown editor for macOS. Its first user is the product owner, who works with technical requirements, plans, and documentation, often alongside Codex and Claude Code. Files remain in their original local directories, in standard Markdown.

## Principles
Fast launch, low memory and idle CPU, no registration, no mandatory AI, minimal dependencies, offline editing, native interface (no browser engine). Favor familiar Mac conventions and a calm green accent.

## Stage 1 acceptance
- Open a directory or individual Markdown file; discover nested .md, .markdown, .mdown and .mkd documents. Ignore hidden files and do not traverse symbolic links in the tree.
- Select a file, keep multiple tabs, switch between them and close tabs without silently losing edits.
- Source editing with undo; explicit Cmd+S save; native reading and split modes; search; configurable font size.
- Preview headings, emphasis, strong, strikethrough, lists, tasks, quotes, tables, links, local images, code, rules. Remote images are not downloaded automatically. Raw HTML shows as source text.
- Open via Finder; recent project directories; create, rename and trash local files/folders.
- Update tree on disk changes; reload clean files; keep dirty content on conflict and block unintended overwrite.
- Support light/dark modes and resizable, collapsible sidebar.

## Stage 2
Store bounded local revision history in Application Support; versions from saves and observed external changes, timestamped checkpoints, compare versions, restore while saving current state first, revert individual changes, navigate colored diff hunks in context. Expand conflict resolution to three-way merge; later Git history.

## Stage 3
Select source fragment, invoke contextual AI action, enter instructions, send minimal necessary context via noninteractive Codex CLI with a structured response; show proposed diff, accept/reject/refine. Revalidate original range/content before applying; provider protocol supports future integrations. Use user's own account/API key. Base editing has no AI dependency.

## Stage 4
Measure with Instruments, stabilize, package, document, prepare GitHub publication and small product site. No public release or service account changes without owner's direction.

## Deferred
Visual/WYSIWYG editing, Git history, remote images, cloud sync, plugin system, indexing and background project-wide search are not initial scope.
