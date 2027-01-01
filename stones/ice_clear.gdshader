shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
stencil_mode read, compare_less_or_equal, 2;
// What has come out of the glass stands in it as it is.
#define GOLD
#define READS
#include "res://stones/ice.gdshaderinc"
