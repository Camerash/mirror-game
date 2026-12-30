shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, depth_test_inverted;
// The part of her that stands behind something, seen through it: the frame of the mirror
// or a fir must never take her away. Each dot is drawn once.
stencil_mode read, write, compare_not_equal, 2;
#define BEHIND
#include "res://world/two_lights_figure.gdshaderinc"
