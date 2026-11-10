-- Default curves and animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/

-- Beziers
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("overshoot",      { type = "bezier", points = { {0.5, 0.9},   {0.1, 1.1}   } })

-- Smooth, unhurried glide (starts gently, decelerates over a long tail)
hl.curve("smooth_glide",   { type = "bezier", points = { {0.25, 1},    {0.5, 1}     } })

-- Springs (Note: Springs ignore 'speed'! Lower stiffness = slower, heavier glide)
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 160, dampening = 25 })
hl.curve("rubber",         { type = "spring", mass = 1, stiffness = 120, dampening = 14 })

-- Animations (higher 'speed' number = longer, slower duration in 100ms units)
hl.animation({ leaf = "global",              enabled = true, speed = 7, bezier = "smooth_glide"                     })
hl.animation({ leaf = "windows",             enabled = true, speed = 7, spring = "easy",         style = "slide"    })
hl.animation({ leaf = "workspaces",          enabled = true, speed = 8, bezier = "smooth_glide", style = "slide"    })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 7, bezier = "smooth_glide", style = "slide top"})
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 7, bezier = "easeInOutCubic", style = "slide bottom"})

-- Sub-leaves for matching slow window movement and fades
hl.animation({ leaf = "windowsMove",         enabled = true, speed = 7, spring = "easy"                             })
hl.animation({ leaf = "fade",                enabled = true, speed = 6, bezier = "smooth_glide"                     })
hl.animation({ leaf = "layers",              enabled = true, speed = 6, bezier = "smooth_glide", style = "slide"    })