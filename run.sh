#!/usr/bin/env bash
# The Pi 4's V3D driver exposes desktop OpenGL 3.1 and raylib 6.0 asks for 3.3, so window
# creation fails with GLXBadFBConfig. Advertising 3.3 works: V3D's GLES 3.1 covers the gap.
export MESA_GL_VERSION_OVERRIDE=3.3
export MESA_GLSL_VERSION_OVERRIDE=330

# odin run builds the executable in the working directory, and the display looks
# for instagram_service/followers.json beside its executable.
cd "$(dirname "$0")" || exit 1
exec odin run . "$@"
