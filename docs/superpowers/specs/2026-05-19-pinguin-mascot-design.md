# Pinguin — Mascotte macOS (Design Spec)

**Date:** 2026-05-19  
**Status:** Approved (approach 1 — Swift + AppKit)

## Goal

A native macOS desktop pet: an animated penguin the user can drag anywhere, click to chat with (OpenAI GPT-4o), and control via context menu and menu bar icon.

## Decisions (locked)

| Topic | Choice |
|-------|--------|
| AI backend | OpenAI GPT-4o, API key in Keychain |
| Presence | Floating window + menu bar icon |
| Chat UX | Compact bubble + expand to panel |
| Stack | Swift 6 + AppKit (`NSPanel`, `NSStatusItem`) + SwiftUI for chat/settings |
| UI language | French (default) |

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│  MenuBarController (NSStatusItem 🐧)                     │
│    show/hide · wave · settings · quit                    │
└──────────────────────────┬──────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────┐
│  FloatingPanelController (NSPanel, transparent, on-top)   │
│  ┌─────────────────┐  ┌──────────────────────────────┐  │
│  │ PenguinView     │  │ ChatCoordinator                │  │
│  │ + StateMachine  │  │  bubble (compact) ↔ panel      │  │
│  │ Lottie/sprites  │  │  SwiftUI NSHostingView         │  │
│  └─────────────────┘  └──────────────┬───────────────┘  │
└────────────────────────────────────────┼──────────────────┘
                                         │
                    ┌────────────────────▼────────────────────┐
                    │ OpenAIService (streaming completions)      │
                    │ KeychainStore · SettingsView             │
                    └──────────────────────────────────────────┘
```

## Components

### FloatingPanelController

- Borderless `NSPanel`, clear background, `level = .floating`
- `collectionBehavior`: `.canJoinAllSpaces`, `.fullScreenAuxiliary`
- Stores frame origin in `UserDefaults` (`panelOriginX`, `panelOriginY`)
- On launch: restore position; if off-screen, center on main screen
- Drag: `mouseDown` + `mouseDragged` on penguin hit area only

### PenguinAnimator / PenguinStateMachine

States: `idle` (loop), `wave` (one-shot → idle), `think` (loop while request), `talk` (loop while streaming).

Transitions driven by `PenguinEvent`: `tapWave`, `startThinking`, `startTalking`, `stopTalking`, `animationEnded`.

### ChatCoordinator

- **Collapsed:** `ChatBubbleView` ~280×140, anchored top-right of panel
- **Expanded:** `ChatPanelView` ~360×480, same anchor corner
- Left-click penguin body toggles bubble visibility (if hidden, show)
- Messages: local session array (not persisted v1)
- Stream tokens append to assistant message in real time

### OpenAIService

- `POST https://api.openai.com/v1/chat/completions`
- Body: `model`, `messages`, `stream: true`
- Parses SSE `data:` lines; yields content deltas
- System prompt (French penguin persona) defined in `PenguinPersona.swift`

### KeychainStore

- Service: `com.pinguin.openai`
- Account: `api-key`
- Settings UI: secure field, Save/Clear, Test connection button

### Menus

**Menu bar:** Afficher/Masquer, Coucou 👋, Réglages…, Quitter  
**Context menu (right-click):** Discuter…, Coucou 👋, Masquer, Réglages…, Quitter

### Settings

- OpenAI API key (Keychain)
- Model picker: `gpt-4o` (default), `gpt-4o-mini`
- Reset penguin position button

## Data flow (chat)

1. User types in bubble → Send
2. `PenguinStateMachine` → `think`
3. `OpenAIService.streamChat(messages:)` async sequence
4. First token → `talk`; append to UI
5. Stream end → `idle`
6. On error → `idle` + error row in chat

## Error handling

| Condition | User-facing behavior |
|-----------|---------------------|
| No API key | Inline message + button open Settings |
| HTTP 401 | « Clé API invalide » |
| HTTP 429 | « Trop de requêtes, réessaie dans un instant » |
| Network | « Pas de connexion banquise » + Retry |
| Empty response | « Le pingouin a perdu sa voix » |

## Out of scope (v1)

- Launch at login
- Multiple pets
- Voice/TTS
- iCloud / history persistence
- MCP / tools

## Testing strategy

- Unit: `PenguinStateMachine`, `OpenAIStreamParser`, `KeychainStore` (mock)
- Manual checklist: drag across screens, bubble↔panel, menu bar hide/show, Keychain round-trip, stream display

## Success criteria

1. Penguin visible, draggable, stays on top
2. Idle animation loops; wave from menu works
3. Click → bubble; expand → panel; streaming replies
4. API key never in plist/logs
5. Menu bar can hide/show without quitting
