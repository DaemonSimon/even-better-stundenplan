#ifndef RUNNER_WEB_BROWSER_H_
#define RUNNER_WEB_BROWSER_H_

#include <flutter_linux/flutter_linux.h>

// Unsichtbare Browser-Instanzen fuer die Anmeldung (Microsoft/IServ) unter
// Linux, als Ersatz fuer flutter_inappwebview, das es fuer Linux nicht gibt.
//
// Kanal "better_stundenplan/browser":
//   create {userAgent, handler}  -> id
//   loadUrl {id, url}
//   evaluate {id, script}        -> String oder null
//   getCookies {url}             -> [{name, value}, ...]  (auch HttpOnly)
//   dispose {id}
// Meldungen an Dart: onLoadStart {id}, onLoadStop {id, url},
//   onLoadError {id, url, message}, onMessage {id, handler, args (JSON)}
//
// WebKitGTK 4.1 wird per dlopen geladen; zum Bauen sind keine
// WebKit-Entwicklerdateien noetig. Fehlt WebKit, antwortet create mit dem
// Fehler "UNAVAILABLE".
void web_browser_register(FlView* view);

#endif  // RUNNER_WEB_BROWSER_H_
