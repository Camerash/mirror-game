shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
stencil_mode read, compare_greater, 2;
#define READS
#include "res://stones/ice.gdshaderinc"
