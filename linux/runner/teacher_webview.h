#ifndef RUNNER_TEACHER_WEBVIEW_H_
#define RUNNER_TEACHER_WEBVIEW_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// Registriert den Kanal "better_stundenplan/webview": Methode "open" mit
// {url, title} zeigt eine Webseite in einem eigenen Fenster (WebKitGTK).
//
// WebKitGTK wird erst beim ersten Öffnen per dlopen geladen. Zum Bauen sind
// daher keine WebKit-Entwicklerdateien nötig, und ohne installiertes WebKit
// antwortet der Kanal mit dem Fehler "UNAVAILABLE" (die App öffnet die Seite
// dann im Browser).
void teacher_webview_register(FlView* view, GtkWindow* parent);

#endif  // RUNNER_TEACHER_WEBVIEW_H_
