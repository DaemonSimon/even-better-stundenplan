#include "teacher_webview.h"

#include <dlfcn.h>
#include <string.h>

namespace {

// Signaturen aus <webkit2/webkit2.h> (WebKitGTK 4.1, GTK 3).
using WebViewNewFn = GtkWidget* (*)();
using LoadUriFn = void (*)(gpointer web_view, const gchar* uri);

WebViewNewFn webkit_web_view_new_fn = nullptr;
LoadUriFn webkit_web_view_load_uri_fn = nullptr;

GtkWindow* parent_window = nullptr;
FlMethodChannel* channel = nullptr;

// Lädt WebKitGTK beim ersten Bedarf. Nur die GTK-3-Variante (4.1/4.0)
// passt zum Flutter-Fenster; webkitgtk-6.0 (GTK 4) wäre unverträglich.
gboolean load_webkit() {
  if (webkit_web_view_new_fn != nullptr && webkit_web_view_load_uri_fn != nullptr) {
    return TRUE;
  }
  const char* candidates[] = {"libwebkit2gtk-4.1.so.0", "libwebkit2gtk-4.0.so.37"};
  for (const char* name : candidates) {
    void* library = dlopen(name, RTLD_NOW | RTLD_GLOBAL);
    if (library == nullptr) continue;
    webkit_web_view_new_fn =
        reinterpret_cast<WebViewNewFn>(dlsym(library, "webkit_web_view_new"));
    webkit_web_view_load_uri_fn =
        reinterpret_cast<LoadUriFn>(dlsym(library, "webkit_web_view_load_uri"));
    if (webkit_web_view_new_fn != nullptr && webkit_web_view_load_uri_fn != nullptr) {
      return TRUE;
    }
    webkit_web_view_new_fn = nullptr;
    webkit_web_view_load_uri_fn = nullptr;
  }
  return FALSE;
}

const gchar* string_arg(FlValue* args, const char* key) {
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    return nullptr;
  }
  FlValue* value = fl_value_lookup_string(args, key);
  if (value == nullptr || fl_value_get_type(value) != FL_VALUE_TYPE_STRING) {
    return nullptr;
  }
  return fl_value_get_string(value);
}

FlMethodResponse* open_page(FlValue* args) {
  const gchar* url = string_arg(args, "url");
  if (url == nullptr || url[0] == '\0') {
    return FL_METHOD_RESPONSE(
        fl_method_error_response_new("BAD_ARGS", "url fehlt", nullptr));
  }
  if (!load_webkit()) {
    return FL_METHOD_RESPONSE(fl_method_error_response_new(
        "UNAVAILABLE", "WebKitGTK ist nicht installiert", nullptr));
  }

  // Eigenes Fenster im Handyformat, wie die App selbst.
  GtkWidget* window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
  const gchar* title = string_arg(args, "title");
  gtk_window_set_title(GTK_WINDOW(window),
                       title != nullptr ? title : "Better Stundenplan");
  gtk_window_set_default_size(GTK_WINDOW(window), 420, 800);
  if (parent_window != nullptr) {
    gtk_window_set_transient_for(GTK_WINDOW(window), parent_window);
    gtk_window_set_destroy_with_parent(GTK_WINDOW(window), TRUE);
    gtk_window_set_position(GTK_WINDOW(window), GTK_WIN_POS_CENTER_ON_PARENT);
  }

  GtkWidget* web_view = webkit_web_view_new_fn();
  gtk_container_add(GTK_CONTAINER(window), web_view);
  webkit_web_view_load_uri_fn(web_view, url);
  gtk_widget_show_all(window);

  return FL_METHOD_RESPONSE(
      fl_method_success_response_new(fl_value_new_bool(TRUE)));
}

void method_call_cb(FlMethodChannel* /*channel*/, FlMethodCall* method_call,
                    gpointer /*user_data*/) {
  g_autoptr(FlMethodResponse) response = nullptr;
  if (strcmp(fl_method_call_get_name(method_call), "open") == 0) {
    response = open_page(fl_method_call_get_args(method_call));
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  fl_method_call_respond(method_call, response, nullptr);
}

}  // namespace

void teacher_webview_register(FlView* view, GtkWindow* parent) {
  parent_window = parent;
  FlEngine* engine = fl_view_get_engine(view);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  // Bleibt für die Laufzeit der App bestehen.
  channel = fl_method_channel_new(fl_engine_get_binary_messenger(engine),
                                  "better_stundenplan/webview",
                                  FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, method_call_cb, nullptr,
                                            nullptr);
}
