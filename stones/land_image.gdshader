shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Its image. The glass leaves it clear, so it says where it is.
stencil_mode write, 3;
const bool mirrored = true;
#define LAND
#include "res://stones/set.gdshaderinc"
