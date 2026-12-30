shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The mirror's glass, only over the images.
stencil_mode read, compare_equal, 1;
#include "res://stones/glass.gdshaderinc"
