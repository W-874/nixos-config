#include <gtk/gtk.h>
#include <string.h>

/* Registered only by the Thunar wrapper. Do not pass this module to children. */
G_MODULE_EXPORT void gtk_module_init(int *argc, char ***argv) {
    (void)argc;
    (void)argv;
    const char *modules = g_getenv("GTK_MODULES");
    if (modules) {
        char **parts = g_strsplit(modules, ":", -1);
        GString *rest = g_string_new(NULL);
        for (int i = 0; parts[i]; ++i) {
            if (!*parts[i] || g_str_has_suffix(parts[i], "/lib/ses-thunar.so")) continue;
            if (rest->len) g_string_append_c(rest, ':');
            g_string_append(rest, parts[i]);
        }
        if (rest->len) g_setenv("GTK_MODULES", rest->str, TRUE);
        else g_unsetenv("GTK_MODULES");
        g_string_free(rest, TRUE);
        g_strfreev(parts);
    }

    GdkScreen *screen = gdk_screen_get_default();
    if (!screen) return;
    GtkSettings *settings = gtk_settings_get_for_screen(screen);
    GtkIconTheme *icons = gtk_icon_theme_get_for_screen(screen);
    gtk_icon_theme_prepend_search_path(icons, SES_SHARE "/icons");
    g_object_set(settings, "gtk-theme-name", "adw-gtk3-dark",
                 "gtk-icon-theme-name", "SES-Codicons", NULL);
    GtkCssProvider *css = gtk_css_provider_new();
    GError *error = NULL;
    if (gtk_css_provider_load_from_path(css, SES_SHARE "/thunar.css", &error)) {
        gtk_style_context_add_provider_for_screen(screen, GTK_STYLE_PROVIDER(css),
                                                  GTK_STYLE_PROVIDER_PRIORITY_USER);
    } else {
        g_warning("SES Thunar CSS: %s", error->message);
        g_error_free(error);
    }
    g_object_unref(css);
}
