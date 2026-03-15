# Force GTK4 to use old OpenGL renderer (gl) instead of new renderer (ngl)
# The new OpenGL renderer triggers a bug in Mali GPU driver (libmali.so.1)
# where glDrawArraysInstanced() causes segmentation faults
# Using 'gl' provides GPU acceleration while avoiding the crash
export GSK_RENDERER=gl
