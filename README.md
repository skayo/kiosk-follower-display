# kiosk-follower-display

A Raspberry Pi kiosk that showed the live Instagram follower count for UVULITES at its booth at Open Sauce 2026.

## How it works

- A Python poller fetches the count every minute and writes it to a JSON file.
- An Odin program reads that file every second and draws the count with raylib.
- Neither program calls the other, so either one can crash or restart on its own.
- If updates stop, the display keeps the last count on screen and marks it `STALE`.

## Highlights

- Each update is written to a temp file, then renamed, so no read sees half a file.
- The poller renews its Instagram token every 50 days, so the token never expires.
- A dead token makes the poller exit and the screen show `updates stopped`.
- `run.sh` overrides the OpenGL version the Pi 4 reports, so raylib can open a window.
- The display goes fullscreen a frame late, because the Pi ignores it any sooner.

Built with Odin, raylib, Python 3, and the Instagram Graph API on a Raspberry Pi 4.
