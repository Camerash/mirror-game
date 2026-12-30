shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The mirror's glass, all but the images.
stencil_mode read, compare_not_equal, 1;
#include "res://stones/glass.gdshaderinc"
