shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The mirror's glass over stones, images and her.
stencil_mode read, compare_not_equal, 0;
#include "res://stones/glass.gdshaderinc"
