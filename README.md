# kiosk-follower-display

A Raspberry Pi kiosk that showed the live Instagram follower count for UVULITES at its booth at Open Sauce 2026.
UVULITES is a tabletop card game, and Open Sauce is a maker festival in San Mateo, California.

## How it works

Two small programs share one JSON file:

- A Python poller, `instagram_service/poll_followers.py`, asks the Instagram Graph API for the follower count once a minute and writes it to `followers.json` beside it.
- An Odin program, `main.odin`, reads that file every second and uses the raylib graphics library to draw the account name, the count, and a countdown to the next update.

Neither program calls the other, so either can crash or restart without taking the other down.
When updates stop, the screen keeps the last good count and marks it `STALE`.

## Highlights

- The poller writes each update to a temporary file and renames it into place, so the display never reads a partial file.
- The countdown runs to the next update time stored in the file, so it can't drift from the count.
- The poller renews its Instagram token after 50 days, before it expires at 60.
- If the token can't be renewed or used, the poller exits and the screen shows `updates stopped`, so someone notices.
- Rate limits and login errors double the wait between requests, and a restart always retries at once.
- Three fixes make the display run on the Pi 4:
  - `run.sh` gets the graphics driver to accept the OpenGL version raylib asks for.
  - The display exits cleanly, instead of crashing, when no window opens.
  - It goes fullscreen only after its window appears, since the Pi ignores an earlier request.

## Stack

Odin, raylib, Python 3 (standard library only), the Instagram Graph API, and a Raspberry Pi 4.

## License

[MIT](LICENSE).
