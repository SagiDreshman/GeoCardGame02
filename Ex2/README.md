# GeoCardGame – Ex2

An iOS card game with **location-based sides**, full **dark mode**, **audio**, and proper **app lifecycle** handling.

This is an extension of Ex1: same gameplay, but with sound effects, background music, dark-mode styling, portrait support for the menu, and pause/resume behaviour when the app goes to the background.

---

## Demo Video

📹 **Watch the demo:** [demo.mov](./demo.mov)

Shows:
1. Menu in landscape and portrait.
2. Dark mode toggle (earth images dim).
3. A full game with card flip sounds + background music.
4. Leaving the app mid-game → timer and music pause. Returning → both resume.

---

## What's New vs. Ex1

| Feature | Ex1 | Ex2 |
|---|---|---|
| Lifecycle (pause/resume on background) | basic | **full** |
| Dark mode | – | **yes (all screens)** |
| Portrait support (menu only) | – | **yes** |
| Background music | – | **yes (auto pause/resume)** |
| Card flip SFX | – | **yes** |
| Win / Game-over SFX | – | **yes (per outcome)** |

---

## Features

### 1. Menu screen (`ViewController`)
- Name input persisted with `UserDefaults`.
- Location-based side selection (`longitude` vs. `34.817549168324334`).
- Earth images dim automatically in dark mode.
- Works in **both landscape and portrait**.

### 2. Game screen (`GameViewController`)
- Locked to landscape (matches the spec mockups).
- Auto-starts, 10 rounds total.
- 5s face-down, 3s face-up per round.
- **Background music** loops during the game.
- **Card flip sound** on every card transition.
- **Lifecycle observers** pause the countdown timer + music when the app moves to the background, and resume from the exact same second when it returns.

### 3. Summary screen (`SummaryViewController`)
- Shows winner and score.
- **Win sound** if the player won.
- **Game-over sound** if the PC won or it was a tie.
- `BACK TO MENU` dismisses the whole stack back to the menu.

---

## Screens

| Menu (light) | Menu (dark) | Game | Summary |
|------|------|------|------|
| _[screenshot]_ | _[screenshot]_ | _[screenshot]_ | _[screenshot]_ |

---

## How to Run

1. Open `Ex2.xcodeproj` in Xcode 15+.
2. Pick an iPhone simulator.
3. Press **⌘R**.
4. Set a mock location: **Features → Location → Custom Location...** (see Ex1 for examples).
5. Toggle dark mode in the simulator: **⇧⌘A** (or **Features → Toggle Appearance**).

> The first launch will prompt for location permission and a player name.

---

## Project Structure

```
Ex2/
├── ViewController.swift          – Menu + dark-mode handling
├── GameViewController.swift      – Game + audio + lifecycle
├── SummaryViewController.swift   – Winner screen, landscape-locked
├── AppDelegate.swift / SceneDelegate.swift
├── Info.plist                    – Location + landscape + portrait
├── Base.lproj/Main.storyboard    – 3 scenes with segues
├── Assets.xcassets               – 52 card images, card back, globes
├── bg_music.mp3                  – Background music (loops)
├── card_flip.mp3                 – Played on every card transition
├── win.mp3                       – Player wins
└── game_over.mp3                 – PC wins or tie
```

---

## Tech Stack

- **Language:** Swift 5
- **UI:** UIKit + Storyboards + Auto Layout
- **Location:** CoreLocation
- **Audio:** AVFoundation (`AVAudioPlayer`)
- **Lifecycle:** `UIApplication.willResignActive` / `didBecomeActive` notifications
- **Persistence:** `UserDefaults`
- **Min iOS:** 17

---

## Lifecycle in Detail

The game pauses correctly when the user leaves the app, so the countdown doesn't "race" while the screen is off:

```swift
@objc private func appWillResignActive() {
    timer?.invalidate()
    timer = nil
    bgMusicPlayer?.pause()
}

@objc private func appDidBecomeActive() {
    if timer == nil, let onFinish = currentOnFinish, remainingSeconds > 0 {
        scheduleTimer(onFinish: onFinish)
    }
    bgMusicPlayer?.play()
}
```

`remainingSeconds` and `currentOnFinish` are kept as properties, so resuming continues the exact same round phase from the exact same second.

---

## Credits

- Card artwork: [Kenney – Playing Cards Pack](https://kenney.nl/assets/playing-cards-pack) (CC0).
- Sound effects: [Pixabay](https://pixabay.com) (free for commercial use).

---

## Author

Created by **Sagi Dreshman** as part of the iOS development course – Assignment 2.
