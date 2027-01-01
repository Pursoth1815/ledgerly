# 0028 Speech goes through the phone's speech app

Status: Accepted (1 Jan 2027).

## Context

The owner wants to say an entry, in Tamil or English, instead of typing it. Loopd has no network use besides the one in ADR 0019, and no AI service. Turning speech into words well, in Tamil too, needs a service or a large model.

## Decision

- **Android's speech recogniser, which is Google's app on the owner's phone, turns speech into words online.** The owner accepts that a spoken entry goes to Google; card and bank details must not. Loopd sends nothing but the language. Names of accounts, cards, people and shops are never sent, even as hints to hear them better.
- **Only after a tap on the mic,** or on Speak in the icon's menu or the quick settings tile, which open the same screen after App lock. Listening ends about a second after the last word, after 3 seconds with no new words when noise goes on, after 7 seconds with nothing said, Stop, or when Loopd leaves the screen.
- **Loopd itself opens no connection and adds no package or key.** Every build, the store one too, needs the microphone permission, asked the first time.
- **Loopd keeps the microphone open itself and hands the sound to the speech app** as one long session (`EXTRA_AUDIO_SOURCE` with `EXTRA_SEGMENTED_SESSION`, `VoiceApiImpl.kt`). Left alone, that app closes the microphone at each short pause and ignores a request to wait (owner's Tecno); starting it again each time lost the words in between. The sound is never kept.
- **The words are read by Loopd's own rules** (`packages/command_parser`), the same as a typed line. They are never called AI.
- **Nothing is saved without Save.** A card of the Review Inbox told to be accepted or deleted is the one exception: it must be the only one that fits everything that was said, it goes where it can be seen, and has Undo. The screen shows exactly what will be saved. When the speech app gives other readings with a different amount, Loopd asks which one.
- **What was heard is never logged or kept.** Logs hold events and counts.

## Alternatives considered

- **A small offline model (TinyASR):** English only, and not ready for a phone.
- **Android's own offline speech:** not wanted by the owner.
- **Google's speech screen:** it stops at the first pause, and shows Google's design.
- **A cloud speech API:** needs a key, a network permission and a price.

## Consequences

- Without internet, or on a phone with no speech app, speaking doesn't work and Loopd offers typing.
- Anything said near the phone while it listens goes to Google, so a card number should not be read out.

## Not Yet Verified

The owner's own voice through pauses (a computer's voice passed on their phone), speech apps other than Google's, Tamil entries and the light's smoothness on the owner's phone. iOS: Coming Soon; the mic opens the + sheet there.
