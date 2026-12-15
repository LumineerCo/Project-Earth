"""Configure the game canvas before Godot creates its WebGL 2 context."""
from pathlib import Path
import sys

# WebKitGTK can try to copy a retained drawing buffer back to the same
# attachment on every frame. The game redraws continuously and needs no
# retained pixels. Leave other contexts and the engine JS untouched.
PATCH = """<script id="project-earth-canvas">
(() => {
    const canvas = document.getElementById("canvas");
    const getContext = canvas.getContext;
    canvas.getContext = function (type, options) {
        if (type === "webgl2") {
            options = { ...options, preserveDrawingBuffer: false };
        }
        return getContext.call(this, type, options);
    };
})();
</script>
"""
MARKER = '<script src="index.js"></script>'


def configure(html):
    if PATCH in html:
        return html
    if html.count(MARKER) != 1 or '<canvas id="canvas"' not in html.partition(MARKER)[0]:
        raise ValueError("Unrecognised Godot web template. Check canvas initialisation order.")
    return html.replace(MARKER, PATCH + MARKER)


if __name__ == "__main__":
    path = Path(sys.argv[1])
    path.write_text(configure(path.read_text(encoding="utf-8")), encoding="utf-8")
