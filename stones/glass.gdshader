shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The mirror's glass over the water and the air.
stencil_mode read, compare_equal, 0;
#include "res://stones/glass.gdshaderinc"
