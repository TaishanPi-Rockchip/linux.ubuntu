# export COGL_DRIVER=gles2
export EGL_PLATFORM=wayland

# Force autovideosink to prefer waylandsink over glimagesink.
# glimagesink hangs on Mali bifrost when doing GL texture upload from camera DMA-BUF.
export GST_PLUGIN_FEATURE_RANK="waylandsink:MAX,glimagesink:0"
