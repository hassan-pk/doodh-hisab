# Changelog

## 1.2.0 — 2026-12-28

- Restyled Hisab and the walkthrough: painted bill board, price stepper,
  hold-to-pay, receipt with a truck driving in, and past receipts.
- Added backup save, send and restore, sharing a receipt as a picture, and
  reopening the newest Hisab after a confirmation.
- Restyled Today and the bottom navigation in Pakistani truck-art colours, with
  bundled Nastaliq and Baloo 2 fonts.
- Added a turnable quantity dial, a number pad for any quantity, undo after
  saving, the running bill and a missed-day reminder on Today.
- Replaced the Record list with a colour-coded month calendar, one-tap day
  editing with undo, and filling a month's missed days with 1 L.
- Switching tabs no longer rebuilds screens: the chosen month and typed price stay.
- The saved celebration plays only when you save, not on every visit.
- Saving no longer moves the quantity buttons.
- Launch opens on a plain teal screen, without a white flash or early spinner.

## 1.1.0 — 2026-10-07

First public release of Doodh Hisab.

- One-tap daily recording: ½, 1, 1½ and 2 litres, plus zero milk and quarter-litre custom quantities.
- Urdu-first labels and dates with smaller English translations and an offline font.
- A minimal cream-and-green interface with original milk artwork and subtle, accessible animations.
- A skippable three-step walkthrough that appears once.
- Monthly history with corrections and clear warnings for paid dates.
- Exact calculations using integer millilitres and paisa.
- Arbitrary-date settlements and permanent payment snapshots.
- SQLite persistence with one entry per local calendar date.
- Sixteen database/widget regression tests, ten domain checks and GitHub Actions CI.
- A universal Android APK supporting Android 7.0 and later.
