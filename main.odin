package main

import "core:fmt"
import "core:os"
import "core:encoding/json"
import "core:strings"
import "core:time"
import rl "vendor:raylib"

// The window opens at the kiosk screen's 1920x515, and the layout is drawn at
// that size and scaled to the height the screen really has.
WINDOW_WIDTH  :: 1920
WINDOW_HEIGHT :: 515

READ_INTERVAL :: 1.0 // seconds between reads of followers.json

// How often the poller rewrites followers.json. Keep it equal to POLL_INTERVAL
// in instagram_service/poll_followers.py, whose default is 60.
POLL_INTERVAL :: 60

// How far past its due time an update may run before the screen calls it overdue.
// It covers the poller's request time and the second between this display's reads.
OVERDUE_GRACE :: 10

// What the poller writes to followers.json. Times are Unix seconds.
Snapshot :: struct {
	followers_count: int,
	username:        string,
	ts:              i64,    // when the count was fetched
	error:           string, // why the poller exited, once it has
}

main :: proc() {
	path, path_err := followers_json_path()
	if path_err != nil {
		fmt.eprintln("Failed to work out the path to followers.json:", path_err)
		return
	}

	rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "UVULITES Live Social Media Counter")
	// InitWindow returns even when it couldn't create a GL context, and
	// CloseWindow would then segfault on raylib's uninitialized render batch.
	// On the Pi 4 the usual cause is the V3D driver, which run.sh works around.
	if !rl.IsWindowReady() {
		fmt.eprintln("Failed to open a window: no usable OpenGL context.")
		fmt.eprintln("On Raspberry Pi, launch with ./run.sh (sets MESA_GL_VERSION_OVERRIDE=3.3).")
		return
	}
	defer rl.CloseWindow()

	rl.HideCursor() // raylib's exit key, Escape, still quits
	rl.SetTargetFPS(60)

	shown: Snapshot
	read_ok := false
	last_read := -READ_INTERVAL // so the first frame reads at once

	for frame := 1; !rl.WindowShouldClose(); frame += 1 {
		// The Pi's window manager ignores a fullscreen request made before the
		// window is mapped, which leaves the window under the desktop panel.
		if frame == 2 {
			rl.ToggleBorderlessWindowed()
		}

		if now := rl.GetTime(); now - last_read >= READ_INTERVAL {
			last_read = now
			snapshot, ok := read_snapshot(path)
			if ok {
				keep_latest(&shown, snapshot)
			}
			read_ok = ok
		}

		rl.BeginDrawing()
		draw_screen(shown, read_ok)
		rl.EndDrawing()
		free_all(context.temp_allocator)
	}
}

draw_screen :: proc(shown: Snapshot, read_ok: bool) {
	rl.ClearBackground(rl.RAYWHITE)

	if shown.ts == 0 {
		size := scaled(60)
		draw_centered("Waiting for data...", (rl.GetScreenHeight() - size) / 2, size, rl.GRAY)
	} else {
		draw_centered(fmt.ctprint(shown.username), scaled(100), scaled(50), rl.GRAY)
		draw_centered(fmt.ctprint(shown.followers_count), scaled(190), scaled(220), rl.DARKGRAY)
	}

	stale := !read_ok
	remaining := shown.ts + POLL_INTERVAL - time.to_unix_seconds(time.now())
	switch {
	case shown.error != "":
		draw_footer("updates stopped", rl.ORANGE)
		stale = true
	case shown.ts == 0:
		// Nothing to count down to yet.
	case remaining > 0:
		draw_footer(fmt.ctprintf("next update in %ds", remaining), rl.GRAY)
	case remaining > -OVERDUE_GRACE:
		draw_footer("update due...", rl.GRAY)
	case:
		draw_footer("update overdue", rl.ORANGE)
		stale = true
	}

	if stale {
		rl.DrawText("STALE", scaled(20), scaled(20), scaled(30), rl.RED)
	}
}

draw_footer :: proc(text: cstring, color: rl.Color) {
	draw_centered(text, scaled(440), scaled(30), color)
}

draw_centered :: proc(text: cstring, y, size: i32, color: rl.Color) {
	width := rl.MeasureText(text, size)
	rl.DrawText(text, (rl.GetScreenWidth() - width) / 2, y, size, color)
}

scaled :: proc(base: i32) -> i32 {
	return i32(f32(base) * f32(rl.GetScreenHeight()) / f32(WINDOW_HEIGHT))
}

// The returned strings live in the temp allocator, so they last until the
// frame ends.
read_snapshot :: proc(path: string) -> (snapshot: Snapshot, ok: bool) {
	data, read_err := os.read_entire_file(path, context.temp_allocator)
	if read_err != nil {
		fmt.println("Error reading file:", path, read_err)
		return
	}
	if err := json.unmarshal(data, &snapshot, allocator = context.temp_allocator); err != nil {
		fmt.println("Error parsing JSON:", err)
		return {}, false
	}
	return snapshot, true
}

keep_latest :: proc(shown: ^Snapshot, snapshot: Snapshot) {
	// An equal ts must still replace what's shown, since the poller writes its
	// error beside the last count's ts.
	if snapshot.ts < shown.ts {
		return
	}
	delete(shown.username)
	delete(shown.error)
	shown^ = snapshot
	shown.username = strings.clone(snapshot.username) // snapshot's strings go when the frame ends
	shown.error = strings.clone(snapshot.error)
}

// Relative to the executable, not the working directory, so the display finds
// the file however it's started.
followers_json_path :: proc() -> (path: string, err: os.Error) {
	exe_dir := os.get_executable_directory(context.temp_allocator) or_return
	return os.join_path({exe_dir, "instagram_service", "followers.json"}, context.allocator)
}
