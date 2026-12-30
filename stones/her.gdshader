shader_type spatial;
render_mode unshaded, shadows_disabled;
// Her, as on the bridge. She says where she is seen, for the glass and for `her_behind`.
stencil_mode write, 2;
#include "res://world/two_lights_figure.gdshaderinc"
