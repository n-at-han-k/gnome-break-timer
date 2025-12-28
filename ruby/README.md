# GNOME Break Timer - Ruby GTK4 Port

A Ruby GTK4/Libadwaita port of GNOME Break Timer, an application that reminds
you to take regular breaks.

## Requirements

- Ruby 3.0+
- GTK4
- Libadwaita 1.x
- GLib/GIO
- ruby-dbus gem
- gtk4 gem (Ruby-GNOME bindings)
- adwaita gem

## Installation

```bash
cd ruby
bundle install
```

## Running

### Daemon (Background Service)

The daemon monitors user activity and manages break scheduling:

```bash
./bin/gnome-break-timer-daemon
```

### Settings Application

The settings app provides a GUI for configuring breaks:

```bash
./bin/gnome-break-timer-settings
```

## Architecture

The application consists of two main components:

### Daemon (`lib/break_timer/daemon/`)

- **Application**: Main GTK application for the daemon
- **BreakManager**: Orchestrates all break types and settings
- **ActivityMonitor**: Tracks user activity (idle/active states)
- **UIManager**: Manages notifications and UI focus
- **Break Types**:
  - **MicroBreak**: Short breaks (default: 30s every 6 min)
  - **RestBreak**: Longer breaks (default: 6 min every 40 min)

### Settings (`lib/break_timer/settings/`)

- **Application**: Main Adwaita application for settings
- **MainWindow**: Main settings window with welcome tour and status
- **BreakManager**: D-Bus client for daemon communication

### Common (`lib/break_timer/common/`)

- **TimeUnit**: Time utilities and constants
- **NaturalTime**: Human-readable time formatting
- **IBreakTimer**: D-Bus interface definitions

## Configuration

Settings are stored via GSettings with the schema `org.gnome.BreakTimer`.

Key settings:
- `enabled`: Master switch for break timer
- `selected-breaks`: Array of enabled break types

Per-break settings (e.g., `org.gnome.BreakTimer.microbreak`):
- `interval-seconds`: Time between breaks
- `duration-seconds`: Length of each break

## License

GPL-3.0-or-later

Original Vala implementation Copyright 2020-2021 Dylan McCall.
Ruby port Copyright 2024.
