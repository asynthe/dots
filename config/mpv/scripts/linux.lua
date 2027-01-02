-- Not in mpv.conf: Windows rejects the value at parse time, even in an inactive profile
if mp.get_property("platform") == "linux" then
    mp.set_property("gpu-context", "wayland")
end
