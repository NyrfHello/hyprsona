-- Default curves and animations, see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Animations/

-- Default beziers (preserved for compatibility + new smooth curves)
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}    } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}       } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}    } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}     } })
hl.curve("overshoot",      { type = "bezier", points = { {0.5, 0.9},   {0.1, 1.1}   } })

-- Added: Silky exponential deceleration & gentle S-curve for fades
hl.curve("fluentDecel",    { type = "bezier", points = { {0.16, 1},    {0.3, 1}     } })
hl.curve("softFade",       { type = "bezier", points = { {0.4, 0},     {0.2, 1}     } })

-- Tuned springs (balanced stiffness-to-dampening ratio for zero harsh snapping)
hl.curve("easy",           { type = "spring", mass = 1, stiffness = 320, dampening = 34 })
hl.curve("silk",           { type = "spring", mass = 1, stiffness = 260, dampening = 30 })
hl.curve("rubber",         { type = "spring", mass = 1, stiffness = 180, dampening = 18 })

-- Animations
hl.animation({ leaf = "global",              enabled = true, speed = 4,   bezier = "fluentDecel" })

-- Window lifecycle split for natural entrance, exit, and tiling movement
hl.animation({ leaf = "windows",             enabled = true, speed = 4,   spring = "easy",        style = "slide" })
hl.animation({ leaf = "windowsIn",           enabled = true, speed = 4,   spring = "easy",        style = "slide" })
hl.animation({ leaf = "windowsOut",          enabled = true, speed = 3.5, bezier = "fluentDecel", style = "popin 85%" })
hl.animation({ leaf = "windowsMove",         enabled = true, speed = 4.5, spring = "silk",        style = "slide" })

-- Fades & Layers
hl.animation({ leaf = "fade",                enabled = true, speed = 3.5, bezier = "softFade" })
hl.animation({ leaf = "layersIn",            enabled = true, speed = 3.5, bezier = "fluentDecel", style = "slidefade 15%" })
hl.animation({ leaf = "layersOut",           enabled = true, speed = 3,   bezier = "softFade",    style = "fade" })

-- Workspaces & Scratchpads
hl.animation({ leaf = "workspaces",          enabled = true, speed = 5.5, bezier = "fluentDecel", style = "slidefade 15%" })
hl.animation({ leaf = "specialWorkspaceIn",  enabled = true, speed = 4.5, spring = "silk",        style = "slidefadevert 15%" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4,   bezier = "fluentDecel", style = "slidefadevert 15%" })