> ## Documentation Index
> Fetch the complete documentation index at: https://superwhisper.com/docs/llms.txt
> Use this file to discover all available pages before exploring further.

# Built-in Modes

> See what each built-in mode does: Message, Super, Mail, Note, Voice to Text, and Meeting on Windows. Pick the right preset for your task.

Superwhisper ships with ready-made modes, each tuned for one task. Create one with the **Create mode** button (the sparkle icon at the top of the **Transcribe** page, called **Modes** on Windows) and pick its **Preset**. **Message** is the recommended preset. This page covers the built-in presets; [Custom](https://superwhisper.com/docs/modes/custom.md) has its own pages.

![The New Mode screen with the preset menu open, listing Message, Voice to Text, Mail, Note, Super, and Custom](https://mintcdn.com/superwhisper/SFDRA4G70egO6eAv/images/screens/mac/modes-preset-picker.png?fit=max\&auto=format\&n=SFDRA4G70egO6eAv\&q=85\&s=84d0152649ae9ee8f2ce7fbe772a74da)

## Message

![Superwhisper's Interface for Message Mode](https://mintcdn.com/superwhisper/SFDRA4G70egO6eAv/images/screens/mac/modes-editor-cloud.png?fit=max\&auto=format\&n=SFDRA4G70egO6eAv\&q=85\&s=90a52d2c3c55d9fe33f5235841631831)

Message Mode applies AI processing to your dictation. It:

* Removes speech artifacts and filler words
* Fixes grammar and punctuation
* Formats text for readability
* Keeps your natural conversation flow
* Follows spoken formatting commands: say "new line" or "new paragraph", or wrap words in "quote … end quote" (Mac 3.3.0 and later)

> [!TIP]
>
> Unlike the transcription-only [Voice to Text](#voice-to-text) mode, Message Mode refines your speech while preserving your tone and communication style.

## Super

Super Mode adapts your dictation to what's on screen. It:

* Adapts messages to match the active application
* Corrects spelling based on app-specific terms, names, and vocabulary
* Converts spoken URLs and email addresses into proper format
* Preserves your tone and intent while improving clarity

### Context awareness

Super Mode uses accessibility APIs to gather three types of context:

> [accordion] 1. Application Context
>
> * Identifies your active application
> * Reads text from current input fields or text editor

> [accordion] 2. Selected Text Context
>
> * Reads any text you've highlighted
> * Uses selection to inform AI processing

> [accordion] 3. Clipboard Context
>
> * Incorporates text copied within 3 seconds of dictation, or during dictation

> [!NOTE]
>
> When Application Context is active, Superwhisper also includes system information: the current date and time, your full name, and your computer name. This lets the AI insert the date, sign off an email with your name, and handle similar context-specific requests.

### Commands

Super Mode lets you dictate commands on selected text. Use commands for text transformation and formatting, not content analysis or generation.

> [card] Works well
>
> "Make this text title case"
> "Convert selection to uppercase"
> "Format my selected text as bullet points"

> [card] Doesn't work well
>
> "Summarize this paragraph"
> "Expand on these ideas"
> "Rewrite this section"

> [!TIP]
>
> Commands are optional. Dictate naturally and Super Mode adapts to your active app, with no text selection or copying needed.

### Super Mode troubleshooting

If Super Mode gives unexpected results, check these common causes:

> [accordion] Command Type Mismatch
>
> * If you are dictating a command, ensure it is related to formatting or text transformation only
> * Review the Commands section above for examples

> [accordion] AI Models
>
> S1-mini can't run Super Mode: it works only in Message and Mail modes. Since Super Mode handles multiple types of context and more complex instructions, it may require advanced language understanding, such as that provided by Claude or GPT models. Using less capable or local models can lead to unexpected results, especially for tasks involving nuanced formatting or contextual adaptation.

> [accordion] Permissions and Timing
>
> * Check system settings for the correct permissions
> * For application context, make sure the correct app window is active
> * For selected text context, verify the text is selected when you trigger the dictation
> * Clipboard text is only processed if copied within 3 seconds of starting your dictation, or while you speak

> [accordion] Verify Processing
>
> Open the dictation in History to review everything that was sent to the AI. This helps you pinpoint whether issues come from context capture, voice, or AI processing.

> [!TIP]
>
> Super Mode focuses on context-aware dictation and formatting. For other kinds of commands with the same context features, use a [Custom Mode](https://superwhisper.com/docs/modes/custom.md).

## Mail

Mail Mode formats your dictation into a professional email structure. It:

* Adds proper salutations, paragraphing, and a sign-off
* Keeps your natural tone and style
* Fixes grammar and punctuation

Mail Mode has a **Tone** slider from Casual to Formal, like Message and Note modes.

## Note

Note Mode structures your dictation as a note. It:

* Improves clarity
* Formats text for readability
* Highlights key points and action items
* Adapts the structure to the topic
* Creates lists and bullet points from your dictation

> [!TIP]
>
> Note Mode works well for lectures, meetings, brainstorming, and quick thought capture.

## Meeting

On macOS, Superwhisper 3.0 replaced Meeting Mode with [Meetings](https://superwhisper.com/docs/meetings/overview.md), which records calls, labels each speaker, and writes a summary. Meeting modes you customized became [summary templates](https://superwhisper.com/docs/meetings/summaries.md#templates).

On Windows, Meeting Mode is still a preset. It structures your dictation into meeting minutes:

* Organizes the text into attendees, action items, and key discussion points
* Highlights key decisions
* Preserves important context while removing redundant content

To record the other side of a call, turn on **Record from system audio** in the mode's [advanced settings](https://superwhisper.com/docs/modes/modes.md#advanced-settings). **Identify Speakers** labels speakers in History's **Speakers** view, but the AI summary doesn't use the labels.

> [card] [Meetings](https://superwhisper.com/docs/meetings/overview.md)
>
> Record, transcribe, and summarize meetings with no bot in the call.

## Voice to Text

![Superwhisper's interface for the Voice to Text mode](https://mintcdn.com/superwhisper/SFDRA4G70egO6eAv/images/screens/mac/modes-editor-voice.png?fit=max\&auto=format\&n=SFDRA4G70egO6eAv\&q=85\&s=4f16ca2b7c9606bf1f5eaf2156f23062)

Voice to Text is transcription only, with no AI processing, so results arrive quickly. The voice model does all the work; match it to your use case:

> [card] Quick dictation
>
> * **S1-Voice (Cloud)**: lowest word error rate on our benchmarks, in 100+ languages.
> * **Parakeet (Local)**: a local option for short dictations (English only; Parakeet Multilanguage for other languages).
> * **Cohere Transcribe (Local)**: the most accurate local model. Nothing you dictate leaves your device.

> [card] Longer recordings
>
> * **Nova 3 (Cloud)**: recommended for long recordings and the best choice for speaker separation.
> * **Other models**: all models can process long recordings, with varying speed and accuracy.

The [Voice models](https://superwhisper.com/docs/models/voice.md) page lists every model's languages, speed, accuracy, and size.

> [!TIP]
>
> For grammar correction or content refinement, use [Message](#message), [Note](#note), or a [Custom mode](https://superwhisper.com/docs/modes/custom.md).


This documentation is built and hosted on [Mintlify](https://mintlify.com), a developer documentation platform.