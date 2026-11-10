-- Default curves and animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/

-- Beziers
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("overshoot",      { type = "bezier", points = { {0.5, 0.9},   {0.1, 1.1}   } })

-- Added smooth exponential deceleration curve (fast initial response, silky landing)
hl.curve("fluent_decel",   { type = "bezier", points = { {0.05, 0.9},  {0.1, 1}     } })

-- Springs (tuned for smoother, critically damped settling without harsh snapping)
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 320, dampening = 32 })
hl.curve("rubber",         { type = "spring", mass = 1, stiffness = 200, dampening = 15 })

-- Animations (all original styles preserved)
hl.animation({ leaf = "global",              enabled = true, speed = 5, bezier = "easeOutQuint"                     })
hl.animation({ leaf = "windows",             enabled = true, speed = 5, spring = "easy",         style = "slide"    })
hl.animation({ leaf = "workspaces",          enabled = true, speed = 6, bezier = "fluent_decel", style = "slide"    })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 4, bezier = "fluent_decel", style = "slide top"})
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4, bezier = "easeOutQuint", style = "slide bottom"})

-- Sub-leaves for smoother window dragging/resizing and fade transitions
hl.animation({ leaf = "windowsMove",         enabled = true, speed = 5, spring = "easy"                             })
hl.animation({ leaf = "fade",                enabled = true, speed = 4, bezier = "easeOutQuint"                     })
hl.animation({ leaf = "layers",              enabled = true, speed = 4, bezier = "fluent_decel", style = "slide"    })