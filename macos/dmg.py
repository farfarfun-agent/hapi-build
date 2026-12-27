"""Finder layout for dmgbuild. The installer does not run any code."""
import os

app = defines["app"]
files = [app]
symlinks = {"Applications": "/Applications"}
icon = os.path.join(app, "Contents", "Resources", "AppIcon.icns")
background = defines["background"]
window_rect = ((200, 160), (600, 360))
icon_size = 112
text_size = 14
icon_locations = {"Hapi.app": (146, 194), "Applications": (454, 194)}
format = "UDZO"
