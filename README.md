# WordLaga

Educational game for kids to help learn spelling words. Aim a spaceship and hit the letters of each word in order. Clear a stage to see the definition and hear it read aloud.

## Play locally

1. In Godot 4.7, import `project.godot` and select **Run Project**.
2. On first launch, spell **CAT** in the tutorial and select **Start**, or select **Skip**. Then choose **Learning Mode** or **Challenger Mode**.
3. Drag to aim and tap **Fire**. On desktop, you can also steer with the arrow keys and fire with the space bar.

Use **Replay tutorial** on the main menu to practice again. The tutorial still opens automatically only once.

Each completed stage earns one point. A run ends when you lose all three health points on a stage or end the run. Each mode saves its own best score locally.

Use **Music** and **Effects** on the menu or pause screen to control them separately. Word and definition narration plays offline. Music gets quieter during narration.

## Development progression

| Milestone | Changes |
| --- | --- |
| First playable build | Added ordered letter hits, touch steering, spoken words, and feedback for incorrect hits. Fixed a crash when a correct hit cleared multiple shots. |
| Arcade controls | Added manual firing, smaller letter targets in a single row, enemy return fire, and a three-point health bar. |
| Stage progression | Expanded from 20 to 40 words of 3–8 letters. Added randomized words and targets, faster enemies, and moving shields in longer stages. |
| Endless runs and definitions | Replaced the fixed campaign with fresh, score-based runs. Added plain-language definitions and a **Hear meaning** button after each stage. |
| WordNet expansion | Added 60 reviewed Open English WordNet entries for a total of 100 offline words. Added an importer for future batches. |
| Learning and Challenger modes | Kept spelling hints and the original enemy behavior in Learning Mode. Challenger Mode adds faster volleys, randomized formations, warned lane swaps, armored enemies, and staggered rows for eight-letter words. |
| First-run practice | Added a one-time CAT stage with no enemy fire, a skip button, and no impact on scores. |
| Music and sound effects | Added an original looping soundtrack, distinct cues for enemy volleys, swap warnings, and player damage, and separate saved audio controls. Music ducks during speech. |
| Tutorial and music polish | Labeled first-run practice as a tutorial, simplified its completion button to **Start**, and replaced the soundtrack with a faster 90s-inspired sci-fi arcade loop. |
| Tutorial replay and player fire | Added a tutorial replay button to the main menu and a distinct sound for player shots. |
| Narration and tutorial polish | Prefer higher-quality installed English voices when available and slow down word and definition narration. The tutorial completion screen offers **Start**. |
| Offline neural narration | Replaced device speech with 200 Kokoro-generated clips covering all 100 words and definitions. The game plays the same narration on every device. |

The current playtest focuses on Challenger difficulty. Vocabulary expansion will resume after gameplay tuning.

## Task list

- [ ] Complete debugging
  - [ ] Playtest on a real phone and tune touch controls, swap warnings, damage feedback, and difficulty
- [x] Add a short, one-time first-run practice stage
- [ ] Increase the word pool
- [x] Add background music and sound effects for enemy fire, enemy position swaps, and player damage
  - [x] Add separate music and effects controls, and lower music during spoken definitions
- [x] Improve text-to-speech for words and definitions
- [x] Remove **Hear meaning** from the tutorial completion screen
- [ ] Remove the debugging-only **Replay tutorial** button from the shipping version
- [ ] Improve the visual style, including fonts, buttons, and game assets
- [ ] Ship for iPhone and/or Android

See [WordNet attribution](WORDNET-ATTRIBUTION.txt) for dictionary sources and licensing.

Narration is generated with [Kokoro 82M](https://huggingface.co/hexgrad/Kokoro-82M) and the Heart voice. For new vocabulary, run `tools/generate_narration.mjs` with Node.js, `kokoro-js@1.2.1`, a local [Kokoro ONNX model](https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX), and a scratch output and cache directory. The script prints its arguments when run without them. Copy the generated index and WAV packs into `audio/narration/` before opening Godot.
