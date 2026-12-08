# kiosk-follower-display

A Raspberry Pi kiosk that showed the live follower count of the UVULITES Instagram account at the game's booth at Open Sauce 2026.
UVULITES is a tabletop card game, and Open Sauce is a maker festival in San Mateo, California.
The kiosk ran on a 1920x515 ultrawide screen and updated on its own.

## How it works

Two small programs share one JSON file:

- A Python poller asks the Instagram Graph API for the follower count once a minute and writes it, with the time the next update is due, to `instagram_service/followers.json`.
- A display program, written in the Odin language with the raylib graphics library, reads that file every second and draws the account name, the count in large type, and a countdown to the next update.

Neither program calls the other, so either can crash or restart without taking the other down.
When updates stop arriving, the screen keeps the last good count and marks it `STALE` in red.
The poller is `instagram_service/poll_followers.py`, the display is `main.odin`, and `run.sh` starts the display on the Pi.

## Highlights

- The poller writes each update to a temporary file and renames it into place, so the display never reads a partly written file.
- The countdown runs to the update time stored in the file, not on a timer of its own, so it can't drift from the count above it.
- The poller renews its Instagram access token by itself after 50 days, before the token expires at 60, so nobody has to make a new one by hand.
- If the token can no longer be renewed or used, the poller exits and the screen shows `updates stopped`, so the failure gets noticed.
- Rate limits and login errors double the wait between requests, and failure counts live only in memory, so a restart always retries at once.
- Three fixes make raylib run on the Pi 4:
  - `run.sh` gets the Pi's graphics driver to accept the OpenGL version raylib asks for.
  - The display exits cleanly, instead of crashing, when no window opens.
  - The display goes fullscreen only once its window appears, since the Pi's desktop ignores an earlier request.

## Stack

Odin, raylib, Python 3 (standard library only), the Instagram Graph API, and a Raspberry Pi 4.

## License

[MIT](LICENSE).
