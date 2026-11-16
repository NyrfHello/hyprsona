-- Look and feel configuration

hl.config({
    general = {
        gaps_in = 3,
        gaps_out = 8,
        border_size = 2,
        extend_border_grab_area = 10,
        resize_on_border = true,
        col = {
            active_border = "rgb(000000)",
            inactive_border = "rgb(000000)",
        },
    },
    group = {
        col = {
            border_active = CACHYLBLUE,
            border_inactive = CACHYGRAY,
            border_locked_active = CACHYDBLUE,
            border_locked_inactive = CACHYGRAY,
        },
        groupbar = {
            col = {
                active = CACHYLGREEN,
                inactive = CACHYGRAY,
                locked_active = CACHYDBLUE,
                locked_inactive = CACHYGRAY,
            },
        },
    },
        decoration = {
            dim_special = 0.2,
            rounding = 5,
            active_opacity = 0.8,
            inactive_opacity = 0.8,
            fullscreen_opacity = 1,
            shadow = {
                enabled = false,
            },
            blur = {
                enabled = false,
                size = 0,
                passes = 0,
                special = false,
            },

    },
})
