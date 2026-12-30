shader_type spatial;
render_mode unshaded, shadows_disabled;
// Her, as on the bridge. The glass never hides her, so she says where she is.
stencil_mode write, 1;
#include "res://world/two_lights_figure.gdshaderinc"
