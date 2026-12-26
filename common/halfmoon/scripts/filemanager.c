/* "Show in folder" in browsers and other apps asks whoever is called
 * org.freedesktop.FileManager1. This is that name. It prints what was asked for,
 * one line each ("ShowItems file:///... file:///..."), and Chooser.qml opens it. */
#include <gio/gio.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/prctl.h>

static const char about[] =
    "<node><interface name='org.freedesktop.FileManager1'>"
    "<method name='ShowFolders'><arg type='as' direction='in'/><arg type='s' direction='in'/></method>"
    "<method name='ShowItems'><arg type='as' direction='in'/><arg type='s' direction='in'/></method>"
    "<method name='ShowItemProperties'><arg type='as' direction='in'/><arg type='s' direction='in'/></method>"
    "</interface></node>";

static void asked(GDBusConnection *bus, const char *who, const char *path, const char *iface,
                  const char *method, GVariant *args, GDBusMethodInvocation *call, gpointer data) {
    GVariantIter *list;
    const char *uri;
    int n = 0;
    g_variant_get(args, "(as&s)", &list, NULL);
    printf("%s", method);
    while (g_variant_iter_next(list, "&s", &uri))
        /* An address has no spaces or line ends. What has them is not one. */
        if (n < 50 && strlen(uri) < 8192 && strpbrk(uri, " \t\r\n") == NULL) {
            printf(" %s", uri);
            n++;
        }
    printf("\n");
    fflush(stdout);
    g_variant_iter_free(list);
    g_dbus_method_invocation_return_value(call, NULL);
}

static const GDBusInterfaceVTable table = { asked, NULL, NULL, { 0 } };

static void ready(GDBusConnection *bus, const char *name, gpointer info) {
    g_dbus_connection_register_object(bus, "/org/freedesktop/FileManager1", info, &table, NULL, NULL, NULL);
}

int main(void) {
    prctl(PR_SET_PDEATHSIG, SIGTERM);
    GDBusNodeInfo *node = g_dbus_node_info_new_for_xml(about, NULL);
    g_bus_own_name(G_BUS_TYPE_SESSION, "org.freedesktop.FileManager1", G_BUS_NAME_OWNER_FLAGS_REPLACE,
                   ready, NULL, NULL, node->interfaces[0], NULL);
    g_main_loop_run(g_main_loop_new(NULL, FALSE));
    return 0;
}
