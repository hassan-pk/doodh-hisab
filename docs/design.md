# Doodh Hisab

The app uses Pakistani truck-art styling: teal #0E3B43, cream #FFF3D6, yellow #FFC93C, magenta #E0336B and turquoise #19B5A5, with painted flowers and a zig-zag trim drawn in code. Sheets are cream with teal text.

A dial shows today's quantity; turning its gold knob picks up to three litres and saves on release. Four quantity buttons, quarter-litre steps, "no milk" and a number pad (up to 100 L) save in one action, with a four-second undo. A stamp and petals mark a successful save. Missing dates are distinct from explicitly recorded zero milk. Paid-period edits, restoring a backup and reopening a Hisab need confirmation. Closing a Hisab takes a 1.1-second hold; screen readers and keyboards get a confirmation sheet instead. Record is a month calendar coloured by quantity (turquoise to 1 L, orange above it, magenta from 2 L, grey for zero, yellow for missed, a lock for paid days). Filling missed days never overwrites an entry or touches a paid period, and can be undone.

Scrollable screens, SafeArea, labelled icons, semantic quantity controls, and large targets support older users. System text scaling is retained; decorative animations respect reduced motion where used.

Urdu appears above smaller English text, with explicit RTL/LTR direction and bundled fonts: Noto Sans Arabic, plus Noto Nastaliq Urdu and Baloo 2 for the truck-art screens (all SIL Open Font License). Quantities retain large, familiar numerals and Urdu litre labels.

Independent tab scrolling. Press scales, rolling totals, the dial, stamp, petals and tab transitions respect reduced motion; no repeating background animations.

A skippable three-step walkthrough explains Today, Record and Hisab on the first launch. Its completion is stored in SQLite settings. No login, network calls, cloud service, ads, or reset control. Backups are JSON files the person saves or sends; restoring validates the whole file and replaces the diary in one transaction. Only the newest Hisab can be reopened, keeping its milk entries; earlier snapshots stay fixed.
