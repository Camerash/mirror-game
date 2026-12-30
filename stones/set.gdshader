shader_type spatial;
render_mode unshaded, shadows_disabled;
// A stone or a fir as it is. It keeps its blue behind the glass, so it says where it is.
stencil_mode write, 1;
const bool mirrored = false;
#include "res://stones/set.gdshaderinc"
