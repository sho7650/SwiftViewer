# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

SwiftViewer is a macOS photo viewer application built with Swift 6 and SwiftUI, targeting macOS 26.0 (Tahoe)+. The app provides comprehensive image viewing capabilities with slideshow functionality, folder browsing, and performance-optimized image caching.

## Records

- 記録：経緯・判断・残った課題は Obsidian Vault の 03_Projects/SwiftViewer/ に残す。Vault の読み書きはスキル obsidian-brain に従う。
- Requirements and their implementation status: `SPECIFICATIONS.md`. Current refactoring plan: `tasks/todo.md`.

## Build and Development Commands

### Building the Project

```bash
# Build for Debug
xcodebuild -project SwiftViewer.xcodeproj -scheme SwiftViewer -configuration Debug build

# Build for Release
xcodebuild -project SwiftViewer.xcodeproj -scheme SwiftViewer -configuration Release build

# Clean build folder
xcodebuild -project SwiftViewer.xcodeproj -scheme SwiftViewer clean
```

### Running Tests

```bash
# Run all tests
xcodebuild -project SwiftViewer.xcodeproj -scheme SwiftViewer -sdk macosx test

# Run specific test target
xcodebuild -project SwiftViewer.xcodeproj -scheme SwiftViewer -sdk macosx -only-testing:SwiftViewerTests test
```

### SwiftLint

Rules live in `.swiftlint.yml`. The tool is not installed by default (`brew install swiftlint`) and is not run in CI yet.

```bash
# Run SwiftLint
swiftlint

# Auto-fix violations
swiftlint --fix
```

## Architecture

### MVVM Pattern

- **Views**: SwiftUI views in `SwiftViewer/Views/`
- **ViewModels**: Observable objects managing view state and business logic
- **Models**: Data structures representing domain objects
- **Repositories**: Data access layer with protocol-based abstraction
- **Services**: Reusable business logic components

### Dependency Injection

- Protocol-based dependency injection for testability
- Dependencies injected through initializers
- Mock implementations for testing

### Key Components

- **ImagePipeline** (`Services/ImagePipeline/`): actor wrapping ImageIO downsampling (`ImageDownsampler`), an `NSCache` bounded by a share of system RAM, and background preloading
- **FileManagerService**: directory scanning and image filtering
- **SettingsManager**: UserDefaults-backed preferences
- **SlideShowService**: slideshow timer
- **TransitionManager / ImageTransitionProtocol**: image transitions; the protocol is kept as the future plugin interface
- **WindowController**: fullscreen and window layering
- **DependencyContainer**: composition root

## Test-Driven Development (TDD) Workflow

1. **Write failing test first** in appropriate test file
2. **Implement minimal code** to make test pass
3. **Refactor** while keeping tests green
4. **Commit** with both test and implementation

### Test Organization

- Unit tests: `SwiftViewerTests/`
- UI tests: `SwiftViewerUITests/`
- Test naming: `test_methodName_expectedBehavior_whenCondition()`

## Git Workflow (GitHub Flow)

### Creating Features

```bash
# Create feature branch
git checkout -b feature/feature-name

# After implementation
git add .
git commit -m "feat: implement feature description"
git push -u origin feature/feature-name
```

### Pull Request Process

1. Create PR with detailed description
2. Ensure all tests pass
3. Code coverage must be 75%+
4. Request review before merge

## Key Requirements

### Supported Image Formats

- JPEG (.jpg, .jpeg)
- HEIC (.heic)
- GIF (.gif) with animation support
- Future: RAW formats via plugin system

### Performance Targets

- Support 10,000+ images in a folder
- Cache response time: <10ms for cached images
- Memory usage: User-configurable limits
- Preload: 10-1000 images (configurable)

### UI/UX Features

- Fullscreen mode (⌘F toggle)
- Slideshow with configurable intervals (1-1800 seconds)
- Keyboard navigation (arrow keys)
- Sort options (name, date, size, random)
- Progress bar with clickable navigation
- Blur effect for non-image areas

### Entitlements Required

- `com.apple.security.app-sandbox`
- `com.apple.security.files.user-selected.read-only`
- `com.apple.security.files.bookmarks.app-scope` (required, not implemented yet)

## Development Guidelines

### File Organization

- One responsibility per file
- Protocol definitions in separate files
- Extensions grouped logically
- Test files mirror source structure

### Code Style

- Follow Swift API Design Guidelines
- Use async/await for asynchronous operations
- Prefer value types where appropriate
- Document public APIs

### Error Handling

- Use custom error types
- Handle corrupted images gracefully
- Request permissions for protected folders
- Log errors appropriately (no print statements)

## Debugging

### Enable Debug Logging

Set UserDefaults key `debugLoggingEnabled` to true

### Common Issues

- **Sandbox violations**: Check entitlements
- **Memory issues**: Review cache configuration
- **Performance**: Profile with Instruments

## Claude Code Behavioral Rules

### CRITICAL: Implementation Prevention Rules

#### Mandatory Plan Mode Usage

**ALWAYS use Plan Mode for these instruction types:**

- "方法を提示" / "提案" / "手順を教え"
- "どうすれば" / "アプローチを" / "戦略を"
- Any request for proposals, methods, or approaches

**Plan Mode Process:**

1. Analyze the request thoroughly
2. Present detailed plan with ExitPlanMode tool
3. Wait for explicit user approval
4. ONLY THEN proceed with implementation

#### Absolute Prohibitions

**NEVER do these without explicit user instruction:**

- Automatic implementation after presenting methods
- File modifications during planning phase
- "While I'm at it" optimizations
- Adding features not specifically requested

#### Two-Phase Confirmation Required

```
Phase 1: Planning (Plan Mode MANDATORY)
- Problem analysis
- Solution proposal
- Implementation steps
- ExitPlanMode call → User approval required

Phase 2: Implementation (ONLY after approval)
- Execute approved plan exactly
- No deviations from approved scope
- No additional "improvements"
```

#### Emergency Stop Triggers

**Immediately cease all activity when detecting:**

- "勝手に" / "無断で" / "指示していない"
- "やめろ" / "停止" / "待て" / "まて"

#### Instruction Classification

```
Proposal-type (→ Plan Mode REQUIRED):
- "方法を提示" → Planning phase
- "手順を説明" → Planning phase
- "アプローチを提案" → Planning phase

Implementation-type (→ Direct execution OK):
- "修正しろ" → Direct implementation
- "実装しろ" → Direct implementation
- "コミットしろ" → Direct implementation
```

#### Verification Checklist

Before ANY file modification, verify:

- ✓ User gave explicit implementation instruction?
- ✓ Plan was approved via ExitPlanMode?
- ✓ Change is within approved scope?
- ✓ No unauthorized additions being made?

**If ANY answer is NO → STOP immediately**

## Roadmap

The 2025 four-phase extension plan (settings, auto-hide, blur, window positioning, interval presets) is implemented. Remaining direction:

- **Transition plugins**: keep `ImageTransitionProtocol` as the plugin interface; a safe plugin-loading mechanism and a public plugin API are future work.
- **Display modes**: Fit and Fill only (Actual Size is being removed; decided 2026-12-17).
- Open requirements (cache settings UI, preload 10-1000, security-scoped bookmarks) are tracked in `SPECIFICATIONS.md`.

### Technical Standards
- **Platform:** Swift 6, SwiftUI, macOS 26.0+
- **Architecture:** MVVM + Dependency Injection
- **Testing:** TDD with 75%+ coverage requirement
- **Performance:** Support 10,000+ images capability
