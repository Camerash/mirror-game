shader_type spatial;
render_mode unshaded, shadows_disabled;
// The old stone door. It is lit as the firs are, and what is in it shines on it.
stencil_mode write, 1;
const bool mirrored = false;
#define DOOR
#include "res://stones/set.gdshaderinc"
