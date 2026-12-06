# Fitora: Workout Planner & Strength Tracker

Fitora is a native iOS app for planning workout routines, logging sets during a session and tracking strength progress over time. It ships with ready-made programs for different equipment setups and a searchable library of 800+ exercises with images and instructions. It also detects personal records automatically. All data stays on the device: no account, no backend.

<p align="center">
  <img src="Apple%20iPhone%2016%20Pro%20Max%20(1320x2868)/Apple%20iPhone%2016%20Pro%20Max%20Screenshot%201.png" width="22%" />
  <img src="Apple%20iPhone%2016%20Pro%20Max%20(1320x2868)/Apple%20iPhone%2016%20Pro%20Max%20Screenshot%202.png" width="22%" />
  <img src="Apple%20iPhone%2016%20Pro%20Max%20(1320x2868)/Apple%20iPhone%2016%20Pro%20Max%20Screenshot%203.png" width="22%" />
  <img src="Apple%20iPhone%2016%20Pro%20Max%20(1320x2868)/Apple%20iPhone%2016%20Pro%20Max%20Screenshot%204.png" width="22%" />
</p>

## Features

### Routines
- Build custom routines organized into **days** (for example Push / Pull / Legs), each with its own exercises.
- **Sample programs** for different setups: Full Gym, Dumbbells Only, Bodyweight, At Home (Bodyweight) and At Home (Pull-Up Bar).
- Copy and rename routines, and set one as your **active routine** for quick access from Home.

### Workout logging
- Log sets with weight and reps, tagged as **Warm Up, Working or Failure** sets, with notes for each set and exercise.
- Supports time-based exercises (planks, cardio).
- A **live session timer** that survives the app going to the background.
- A **rest timer** with a local notification when rest is over, even while the app is closed.
- A **workout summary** at the end showing exercises performed and any new personal records.

### Exercise library
- 800+ exercises loaded from the open-source [free-exercise-db](https://github.com/yuhonas/free-exercise-db), with [wrkout/exercises.json](https://github.com/wrkout/exercises.json) as a fallback source.
- Search and view step-by-step instructions, target muscles, equipment and form images (with a full-screen image viewer).
- Create your own **custom exercises**.

### Progress tracking
- **Strength progression charts** for each exercise (Swift Charts).
- **Estimated one-rep max** (Epley formula) shown for each logged set.
- **Automatic PR detection** after every workout, compared with your previous best.
- A **calendar log** that highlights workout days, with details for each workout.
- **Body stats:** track weight and body-fat % over 7- and 30-day ranges, with a goal line.
- **Metric and imperial** units.

### Onboarding
- An interactive in-app **tutorial** with spotlight tooltips that walks new users through the main features. It can be replayed from Settings.

## Tech stack

- **Swift 5, SwiftUI**, MVVM with a single `ObservableObject` view model
- **Swift Charts** for progression and body-stat graphs
- **Swift concurrency** (`async`/`await`) with `URLSession` for loading the exercise database, plus an in-memory image cache
- **UserNotifications** for rest-timer alerts
- **Codable + UserDefaults** for storing routines, history, custom exercises and profile on the device
- iOS 16.0+

## Project structure

```
Fitora/
  FitoraApp.swift              App entry point
  ContentView.swift            Tab bar: Home · Exercises · Log · Settings
  Models/                      Routine, WorkoutDay, Exercise, WorkoutSet, history and body stats
  ViewModels/
    FitoraViewModel.swift      App state, persistence, timers, PR detection
  Views/                       Home, routines, logging, workout summary, settings
    Tutorial/                  Spotlight tutorial overlay and tooltips
  ExerciseDB/
    Services/ExerciseService.swift   Fetches and normalizes the exercise database
    Models/, ViewModels/, Views/     Exercise library, detail view and charts
  Data/                        Sample programs and tutorial content
```

## Getting started

Requires Xcode 15+ (iOS 16 SDK or later).

```bash
git clone https://github.com/ctrlbar/fitora.git
open fitora/Fitora.xcodeproj
```

Choose an iPhone simulator and press **Run**. No API keys or backend are needed. The exercise library is downloaded from GitHub on first launch.

## Acknowledgements

Exercise data and images come from [yuhonas/free-exercise-db](https://github.com/yuhonas/free-exercise-db) and [wrkout/exercises.json](https://github.com/wrkout/exercises.json).
