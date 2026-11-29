import ctypes as c
from pathlib import Path
import sys


class Rectangle(c.Structure):
    _fields_ = [(key, c.c_double) for key in ("x", "y", "width", "height")]


cairo = c.CDLL("libcairo.so.2")
rsvg = c.CDLL("librsvg-2.so.2")
gobject = c.CDLL("libgobject-2.0.so.0")
ptr = c.c_void_p


def bind(lib, name, result, *args):
    function = getattr(lib, name)
    function.restype = result
    function.argtypes = args
    return function


open_svg = bind(rsvg, "rsvg_handle_new_from_file", ptr, c.c_char_p, ptr)
render = bind(rsvg, "rsvg_handle_render_document", c.c_int, ptr, ptr, c.POINTER(Rectangle), ptr)
surface_create = bind(cairo, "cairo_image_surface_create", ptr, c.c_int, c.c_int, c.c_int)
context_create = bind(cairo, "cairo_create", ptr, ptr)
write_png = bind(cairo, "cairo_surface_write_to_png", c.c_int, ptr, c.c_char_p)
free_context = bind(cairo, "cairo_destroy", None, ptr)
free_surface = bind(cairo, "cairo_surface_destroy", None, ptr)
unref = bind(gobject, "g_object_unref", None, ptr)

for icon in sorted(Path(sys.argv[1]).glob("*/*.svg")):
    handle = open_svg(bytes(icon), None)
    if not handle:
        raise RuntimeError(f"could not open {icon}")
    surface = surface_create(0, 96, 96)
    context = context_create(surface)
    try:
        if not render(handle, context, Rectangle(0, 0, 96, 96), None):
            raise RuntimeError(f"could not render {icon}")
        if write_png(surface, bytes(icon.with_suffix(".png"))) != 0:
            raise RuntimeError(f"could not write PNG for {icon}")
    finally:
        free_context(context)
        free_surface(surface)
        unref(handle)
