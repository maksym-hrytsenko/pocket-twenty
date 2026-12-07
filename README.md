# 20·20·20

Break reminders for work at a screen, based on the 20-20-20 rule. A module of the [Pocket](https://github.com/maksym-hrytsenko/pocket) iOS hub.

[Українська версія](README.uk.md)

## Features

- **Every 20 minutes:** look into the distance for 20 seconds.
- **Every 2 hours:** stand up and walk for a few minutes.
- **On chosen days:** a reminder to start a session.
- Intervals, distance and duration are adjustable.
- "Done" and "Skip" buttons in the notification record the answer in the statistics without opening the app.

## How it works

iOS allows 64 pending notifications per app, and the whole hub shares them. The module uses at most 40 and schedules them in a sliding window. The window is refilled when the hub launches, becomes active or gets a background refresh.

| Path | Contents |
|---|---|
| `Sources/TwentyCore` | Settings, notification scheduler and statistics, without system frameworks |
| `Sources/TwentyStorage` | Settings, session and history |
| `Sources/Twenty` | Entry point, screens, notifications, texts in three languages |

## Run it

Requires [`pocket-kit`](https://github.com/maksym-hrytsenko/pocket-kit) in `../pocket-kit`.

```bash
make test      # iOS Simulator
```

To run it on an iPhone, use `make local` in the Pocket folder.

Documentation (in Ukrainian): [features](docs/FEATURES.md), [architecture](docs/ARCHITECTURE.md).
