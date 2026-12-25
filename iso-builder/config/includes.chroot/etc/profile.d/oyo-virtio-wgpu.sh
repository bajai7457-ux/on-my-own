# Work around cosmic-panel / wgpu Vulkan pixel-strip artifacts under virtualized virtio-pci GPUs.
# Leaves real Intel, AMD, and NVIDIA hardware GPUs on native Vulkan wgpu untouched.
if [ -e /sys/class/drm/card0/device/driver ]; then
    _oyo_gpu_drv="$(basename "$(readlink -f /sys/class/drm/card0/device/driver)" 2>/dev/null || true)"
    if [ "$_oyo_gpu_drv" = "virtio-pci" ]; then
        export WGPU_BACKEND="${WGPU_BACKEND:-gl}"
    fi
    unset _oyo_gpu_drv
fi
