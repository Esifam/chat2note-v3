# chat2note

<p align="center">
  <img src="assets/branding/chat2notes_icon_1024.png" width="128" height="128" alt="chat2note icon" />
</p>

<p align="center">
  <strong>A companion app for note-taking — send text, images, and audio to AI with one tap, which automatically organizes them into notes and saves them to your designated folders.</strong>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#installation--usage">Installation & Usage</a> ·
  <a href="#configuration">Configuration</a> ·
  <a href="#tech-stack">Tech Stack</a> ·
  <a href="#license">License</a>
</p>

<p align="center">
  English · <a href="README.md">简体中文</a>
</p>

---

## Features

- 📝 **One-Tap Send** — Quickly send text, images, and audio to AI via the system share menu or the in-app chat interface
- 🤖 **AI Auto-Organize** — AI analyzes content based on a system prompt and organizes it into structured Markdown notes
- 📁 **Save to Designated Folders** — Each contact is bound to a folder; generated notes are automatically saved to the corresponding location for apps like Obsidian to read directly
- 🔔 **Background Send** — Trigger AI processing directly from notification quick replies
- 🖼️ **Image Support** — Send images; AI recognizes image content and embeds references in the note
- 🎙️ **Audio Recording** — Record audio directly in the app; Insert the record into a note; As ASR is typically handled by a separate model, transcribing audio content is not currently supported.
- 💬 **Chat-Style UI** — A messaging-app-like interaction where each folder is a "contact"; long-press the avatar to edit, long-press the body to reorder
- 🔗 **Multi API Formats** — Supports both OpenAI and Anthropic API formats, compatible with various third-party services; Built-in optimized support for image request formats for multimodal models such as Minimax-m3 and MIMO-v2.5.
- 🎨 **Custom Output** — Customize system prompt, output file extension, temperature, max tokens, and more
- 📋 **Config Import/Export** — Import and export all settings as JSON
- 🌗 **Theme & Font** — Follow system / light / dark theme with adjustable hue and font size
- 🌍 **Multilingual UI** — Supports Simplified Chinese, English, French, Russian, Spanish, and Japanese

## Screenshots

<!-- Add app screenshots here -->

> 📌 Screenshots coming soon

## Installation & Usage

### Requirements

- Android 8.0 (API 26) or above
- "All files access" permission required to save notes to designated folders

### Installation

1. Download the latest APK from the [Releases](../../releases) page
2. Open the app and go to Settings to configure your API Key, Base URL, and model name
3. Grant "All files access" permission
4. Create a contact on the Contacts page and bind it to a target folder
5. Start sending content — AI will automatically organize and save notes

### Usage

| Action                             | Description                                                                                 |
| ---------------------------------- | ------------------------------------------------------------------------------------------- |
| **System Share**             | In any app, choose "Share to chat2note" — content is sent to the current contact           |
| **In-App Chat**              | Open the app, select a contact, and type text, pick images, or record audio in the chat box |
| **Long-press Avatar**        | Edit contact (name, emoji, color, bound folder)                                             |
| **Long-press Body**          | Drag to reorder contacts                                                                    |
| **Notification Quick Reply** | Trigger AI processing from notification quick reply (background send)                       |

## Configuration

The following parameters can be configured in the Settings page:

| Parameter        | Default                       | Description                                                           |
| ---------------- | ----------------------------- | --------------------------------------------------------------------- |
| API Key          | —                            | Your AI service API key                                               |
| Base URL         | `https://api.openai.com/v1` | API base URL; can be replaced with a third-party service              |
| Model Name       | `gpt-4o-mini`               | Name of the model to use                                              |
| API Format       | `openai`                    | `openai` or `anthropic`                                           |
| Extra Params     | —                            | Additional JSON request parameters, e.g.`stream`, `thinking.type` |
| Output Extension | `.md`                       | File extension for generated notes                                    |
| Max Tokens       | `2048`                      | Maximum output tokens                                                 |
| System Prompt    | Built-in default              | Customize AI note-organizing rules and format                         |
| Temperature      | `0.2`                       | Generation temperature                                                |

### Default System Prompt

The default system prompt organizes content into Markdown notes with YAML frontmatter containing `title`, `date`, and `tags` fields, with 2-5 tags appended at the end. You can fully customize this prompt to change the output format.

## Tech Stack

- **Framework**: Flutter (Dart 3.12+)
- **State Management**: Riverpod
- **Database**: SQLite (sqlite3)

## Project Structure

```
lib/
├── main.dart                  # App entry point
├── background_send.dart       # Background send handling
├── core/
│   └── theme.dart             # Theme configuration
├── data/
│   └── database.dart          # SQLite database service
├── domain/
│   ├── default_settings.dart  # Default settings & constants
│   ├── filename.dart          # Filename generation
│   ├── models.dart            # Data models
│   └── search_hit.dart        # Search result model
├── l10n/                      # Internationalization files
├── services/
│   ├── audio_recorder_service.dart  # Audio recording
│   ├── image_picker_service.dart   # Image picking
│   ├── note_writer.dart            # Note writing
│   ├── openai_client.dart          # AI API client
│   └── share_intent.dart          # Share intent handling
├── state/
│   ├── app_state.dart         # App state management
│   └── providers.dart         # Riverpod providers
└── ui/
    ├── shell.dart             # Main shell
    ├── splash.dart            # Splash screen
    ├── address/               # Contact list
    ├── chat/                  # Chat interface
    └── settings/              # Settings interface
```

## License

This project is for personal use only. See [LICENSE](LICENSE) if applicable.
