#include <stdlib.h>

extern void PixelCityWallpaperBootstrap(void);

__attribute__((constructor))
static void pixel_city_wallpaper_init(void) {
    const char *enabled = getenv("PIXEL_CITY_WALLPAPER_HOST");
    if (enabled == NULL || enabled[0] != '1') {
        return;
    }
    /* Immediately clear injection env vars so child processes (e.g. osascript) never inherit it. */
    unsetenv("DYLD_INSERT_LIBRARIES");
    unsetenv("PIXEL_CITY_WALLPAPER_HOST");
    PixelCityWallpaperBootstrap();
}
