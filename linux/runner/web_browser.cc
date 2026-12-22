#include "web_browser.h"

#include <dlfcn.h>
#include <gtk/gtk.h>
#include <string.h>

#include <map>
#include <string>

namespace {

// --- Signaturen aus WebKitGTK 4.1 / JavaScriptCore / libsoup 3 -------------

using UserContentManagerNewFn = gpointer (*)();
using RegisterHandlerFn = gboolean (*)(gpointer manager, const gchar* name);
using UserScriptNewFn = gpointer (*)(const gchar* source, int frames, int time,
                                     const gchar* const* allow,
                                     const gchar* const* block);
using AddScriptFn = void (*)(gpointer manager, gpointer script);
using UserScriptUnrefFn = void (*)(gpointer script);
using WebViewNewWithManagerFn = GtkWidget* (*)(gpointer manager);
using LoadUriFn = void (*)(gpointer web_view, const gchar* uri);
using GetUriFn = const gchar* (*)(gpointer web_view);
using GetSettingsFn = gpointer (*)(gpointer web_view);
using SetUserAgentFn = void (*)(gpointer settings, const gchar* agent);
using EvaluateFn = void (*)(gpointer web_view, const gchar* script,
                            gssize length, const gchar* world,
                            const gchar* source_uri, GCancellable* cancellable,
                            GAsyncReadyCallback callback, gpointer data);
using EvaluateFinishFn = gpointer (*)(gpointer web_view, GAsyncResult* result,
                                      GError** error);
using ContextGetDefaultFn = gpointer (*)();
using GetCookieManagerFn = gpointer (*)(gpointer context);
using GetCookiesFn = void (*)(gpointer manager, const gchar* uri,
                              GCancellable* cancellable,
                              GAsyncReadyCallback callback, gpointer data);
using GetCookiesFinishFn = GList* (*)(gpointer manager, GAsyncResult* result,
                                      GError** error);
using StopLoadingFn = void (*)(gpointer web_view);
using JsResultGetValueFn = gpointer (*)(gpointer result);
using JscValueToStringFn = char* (*)(gpointer value);
using JscValueIsFn = gboolean (*)(gpointer value);
using JscValueGetTypeFn = GType (*)();
using SoupCookieGetFn = const char* (*)(gpointer cookie);
using SoupCookieFreeFn = void (*)(gpointer cookie);

struct Api {
  UserContentManagerNewFn user_content_manager_new;
  RegisterHandlerFn register_handler;
  UserScriptNewFn user_script_new;
  AddScriptFn add_script;
  UserScriptUnrefFn user_script_unref;
  WebViewNewWithManagerFn web_view_new;
  LoadUriFn load_uri;
  GetUriFn get_uri;
  GetSettingsFn get_settings;
  SetUserAgentFn set_user_agent;
  EvaluateFn evaluate;
  EvaluateFinishFn evaluate_finish;
  ContextGetDefaultFn context_get_default;
  GetCookieManagerFn get_cookie_manager;
  GetCookiesFn get_cookies;
  GetCookiesFinishFn get_cookies_finish;
  StopLoadingFn stop_loading;
  JsResultGetValueFn js_result_get_value;
  JscValueToStringFn jsc_to_string;
  JscValueIsFn jsc_is_undefined;
  JscValueIsFn jsc_is_null;
  JscValueGetTypeFn jsc_value_get_type;
  SoupCookieGetFn cookie_name;
  SoupCookieGetFn cookie_value;
  SoupCookieFreeFn cookie_free;
};

Api api;
gboolean api_loaded = FALSE;

template <typename T>
bool bind(void* library, const char* name, T& target) {
  target = reinterpret_cast<T>(dlsym(library, name));
  return target != nullptr;
}

gboolean load_api() {
  if (api_loaded) return TRUE;
  void* webkit = dlopen("libwebkit2gtk-4.1.so.0", RTLD_NOW | RTLD_GLOBAL);
  void* jsc = dlopen("libjavascriptcoregtk-4.1.so.0", RTLD_NOW | RTLD_GLOBAL);
  void* soup = dlopen("libsoup-3.0.so.0", RTLD_NOW | RTLD_GLOBAL);
  if (webkit == nullptr || jsc == nullptr || soup == nullptr) return FALSE;
  bool ok =
      bind(webkit, "webkit_user_content_manager_new",
           api.user_content_manager_new) &&
      bind(webkit, "webkit_user_content_manager_register_script_message_handler",
           api.register_handler) &&
      bind(webkit, "webkit_user_script_new", api.user_script_new) &&
      bind(webkit, "webkit_user_content_manager_add_script", api.add_script) &&
      bind(webkit, "webkit_user_script_unref", api.user_script_unref) &&
      bind(webkit, "webkit_web_view_new_with_user_content_manager",
           api.web_view_new) &&
      bind(webkit, "webkit_web_view_load_uri", api.load_uri) &&
      bind(webkit, "webkit_web_view_get_uri", api.get_uri) &&
      bind(webkit, "webkit_web_view_get_settings", api.get_settings) &&
      bind(webkit, "webkit_settings_set_user_agent", api.set_user_agent) &&
      bind(webkit, "webkit_web_view_evaluate_javascript", api.evaluate) &&
      bind(webkit, "webkit_web_view_evaluate_javascript_finish",
           api.evaluate_finish) &&
      bind(webkit, "webkit_web_context_get_default", api.context_get_default) &&
      bind(webkit, "webkit_web_context_get_cookie_manager",
           api.get_cookie_manager) &&
      bind(webkit, "webkit_cookie_manager_get_cookies", api.get_cookies) &&
      bind(webkit, "webkit_cookie_manager_get_cookies_finish",
           api.get_cookies_finish) &&
      bind(webkit, "webkit_web_view_stop_loading", api.stop_loading) &&
      bind(webkit, "webkit_javascript_result_get_js_value",
           api.js_result_get_value) &&
      bind(jsc, "jsc_value_to_string", api.jsc_to_string) &&
      bind(jsc, "jsc_value_is_undefined", api.jsc_is_undefined) &&
      bind(jsc, "jsc_value_is_null", api.jsc_is_null) &&
      bind(jsc, "jsc_value_get_type", api.jsc_value_get_type) &&
      bind(soup, "soup_cookie_get_name", api.cookie_name) &&
      bind(soup, "soup_cookie_get_value", api.cookie_value) &&
      bind(soup, "soup_cookie_free", api.cookie_free);
  api_loaded = ok ? TRUE : FALSE;
  return api_loaded;
}

// Stellt window.flutter_inappwebview.callHandler in jedem Frame bereit
// (so wie unter Android/iOS) und leitet Aufrufe an WebKit weiter.
constexpr const char* kBridgeName = "bstBridge";
constexpr const char* kBridgeScript =
    "(function(){if(window.flutter_inappwebview)return;"
    "window.flutter_inappwebview={callHandler:function(name){"
    "var args=Array.prototype.slice.call(arguments,1);"
    "try{window.webkit.messageHandlers.bstBridge.postMessage("
    "JSON.stringify({name:name,args:args}));}catch(e){}"
    "return Promise.resolve();}};})();";

// --- Zustand -----------------------------------------------------------------

struct Browser {
  int64_t id;
  GtkWidget* window;  // GtkOffscreenWindow: rendert, ist aber unsichtbar.
  GtkWidget* web_view;
  gpointer content_manager;
};

FlMethodChannel* channel = nullptr;
std::map<int64_t, Browser*> browsers;
int64_t next_id = 1;

void send_event(const char* method, FlValue* args) {
  fl_method_channel_invoke_method(channel, method, args, nullptr, nullptr,
                                  nullptr);
}

Browser* find_browser(gpointer web_view) {
  for (auto& entry : browsers) {
    if (entry.second->web_view == web_view) return entry.second;
  }
  return nullptr;
}

// JSCValue -> String, oder nullptr bei undefined/null.
FlValue* jsc_to_fl(gpointer value) {
  if (value == nullptr || api.jsc_is_undefined(value) ||
      api.jsc_is_null(value)) {
    return fl_value_new_null();
  }
  char* text = api.jsc_to_string(value);
  FlValue* result = fl_value_new_string(text != nullptr ? text : "");
  g_free(text);
  return result;
}

// --- Signale -------------------------------------------------------------------

// load-changed: 0 = gestartet, 3 = fertig.
void on_load_changed(GtkWidget* web_view, int load_event, gpointer) {
  Browser* browser = find_browser(web_view);
  if (browser == nullptr) return;
  g_autoptr(FlValue) args = fl_value_new_map();
  fl_value_set_string_take(args, "id", fl_value_new_int(browser->id));
  if (load_event == 0) {
    send_event("onLoadStart", args);
  } else if (load_event == 3) {
    const gchar* uri = api.get_uri(web_view);
    fl_value_set_string_take(args, "url",
                             fl_value_new_string(uri != nullptr ? uri : ""));
    send_event("onLoadStop", args);
  }
}

gboolean on_load_failed(GtkWidget* web_view, int, const gchar* uri,
                        GError* error, gpointer) {
  Browser* browser = find_browser(web_view);
  if (browser == nullptr) return FALSE;
  g_autoptr(FlValue) args = fl_value_new_map();
  fl_value_set_string_take(args, "id", fl_value_new_int(browser->id));
  fl_value_set_string_take(args, "url",
                           fl_value_new_string(uri != nullptr ? uri : ""));
  fl_value_set_string_take(
      args, "message",
      fl_value_new_string(error != nullptr ? error->message : ""));
  send_event("onLoadError", args);
  return FALSE;
}

// script-message-received::bstBridge. WebKitGTK 4.1 uebergibt ein
// WebKitJavascriptResult, neuere Versionen direkt einen JSCValue; welcher
// Typ ankommt, verraet die Signal-Beschreibung (siehe create_browser).
GType message_param_type = G_TYPE_INVALID;

void on_script_message(gpointer manager, gpointer message, gpointer) {
  Browser* browser = nullptr;
  for (auto& entry : browsers) {
    if (entry.second->content_manager == manager) browser = entry.second;
  }
  if (browser == nullptr || message == nullptr) return;
  gpointer value = message_param_type == api.jsc_value_get_type()
                       ? message
                       : api.js_result_get_value(message);
  g_autoptr(FlValue) payload = jsc_to_fl(value);
  g_autoptr(FlValue) args = fl_value_new_map();
  fl_value_set_string_take(args, "id", fl_value_new_int(browser->id));
  fl_value_set_string(args, "payload", payload);
  send_event("onMessage", args);
}

// --- Methoden --------------------------------------------------------------------

const gchar* string_arg(FlValue* args, const char* key) {
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    return nullptr;
  }
  FlValue* value = fl_value_lookup_string(args, key);
  return value != nullptr && fl_value_get_type(value) == FL_VALUE_TYPE_STRING
             ? fl_value_get_string(value)
             : nullptr;
}

Browser* browser_arg(FlValue* args) {
  if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_MAP) {
    return nullptr;
  }
  FlValue* id = fl_value_lookup_string(args, "id");
  if (id == nullptr || fl_value_get_type(id) != FL_VALUE_TYPE_INT) {
    return nullptr;
  }
  auto found = browsers.find(fl_value_get_int(id));
  return found == browsers.end() ? nullptr : found->second;
}

FlMethodResponse* error_response(const char* code, const char* message) {
  return FL_METHOD_RESPONSE(fl_method_error_response_new(code, message, nullptr));
}

FlMethodResponse* create_browser(FlValue* args) {
  if (!load_api()) {
    return error_response("UNAVAILABLE", "WebKitGTK 4.1 ist nicht installiert");
  }
  auto* browser = new Browser();
  browser->id = next_id++;
  browser->content_manager = api.user_content_manager_new();

  gpointer script = api.user_script_new(kBridgeScript, /*ALL_FRAMES*/ 0,
                                        /*DOCUMENT_START*/ 0, nullptr, nullptr);
  api.add_script(browser->content_manager, script);
  api.user_script_unref(script);
  api.register_handler(browser->content_manager, kBridgeName);
  if (message_param_type == G_TYPE_INVALID) {
    GSignalQuery query;
    g_signal_query(g_signal_lookup("script-message-received",
                                   G_OBJECT_TYPE(browser->content_manager)),
                   &query);
    message_param_type = query.n_params > 0
                             ? (query.param_types[0] & ~G_SIGNAL_TYPE_STATIC_SCOPE)
                             : G_TYPE_NONE;
  }
  g_signal_connect(browser->content_manager,
                   "script-message-received::bstBridge",
                   G_CALLBACK(on_script_message), nullptr);

  browser->web_view = api.web_view_new(browser->content_manager);
  const gchar* agent = string_arg(args, "userAgent");
  if (agent != nullptr && agent[0] != '\0') {
    api.set_user_agent(api.get_settings(browser->web_view), agent);
  }
  g_signal_connect(browser->web_view, "load-changed",
                   G_CALLBACK(on_load_changed), nullptr);
  g_signal_connect(browser->web_view, "load-failed",
                   G_CALLBACK(on_load_failed), nullptr);

  // Unsichtbar, aber "echt" gerendert: Seiten verhalten sich wie im
  // sichtbaren Browser (Microsoft prueft das teilweise).
  browser->window = gtk_offscreen_window_new();
  gtk_window_set_default_size(GTK_WINDOW(browser->window), 420, 800);
  gtk_container_add(GTK_CONTAINER(browser->window), browser->web_view);
  gtk_widget_show_all(browser->window);

  browsers[browser->id] = browser;
  return FL_METHOD_RESPONSE(
      fl_method_success_response_new(fl_value_new_int(browser->id)));
}

FlMethodResponse* load_url(FlValue* args) {
  Browser* browser = browser_arg(args);
  const gchar* url = string_arg(args, "url");
  if (browser == nullptr || url == nullptr) {
    return error_response("BAD_ARGS", "id oder url fehlt");
  }
  api.load_uri(browser->web_view, url);
  return FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
}

void destroy_browser(Browser* browser) {
  api.stop_loading(browser->web_view);
  g_signal_handlers_disconnect_by_data(browser->web_view, nullptr);
  gtk_widget_destroy(browser->window);
  g_object_unref(browser->content_manager);
  delete browser;
}

FlMethodResponse* dispose_browser(FlValue* args) {
  Browser* browser = browser_arg(args);
  if (browser != nullptr) {
    browsers.erase(browser->id);
    destroy_browser(browser);
  }
  return FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
}

// evaluate und getCookies antworten asynchron.
void on_evaluated(GObject* web_view, GAsyncResult* result, gpointer data) {
  auto* call = static_cast<FlMethodCall*>(data);
  GError* error = nullptr;
  gpointer value = api.evaluate_finish(web_view, result, &error);
  g_autoptr(FlMethodResponse) response = nullptr;
  if (error != nullptr) {
    // Wie flutter_inappwebview: Skriptfehler ergeben null, keine Ausnahme.
    g_error_free(error);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else {
    g_autoptr(FlValue) converted = jsc_to_fl(value);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(converted));
  }
  if (value != nullptr) g_object_unref(value);
  fl_method_call_respond(call, response, nullptr);
  g_object_unref(call);
}

void on_cookies(GObject* manager, GAsyncResult* result, gpointer data) {
  auto* call = static_cast<FlMethodCall*>(data);
  GError* error = nullptr;
  GList* cookies = api.get_cookies_finish(manager, result, &error);
  g_autoptr(FlValue) list = fl_value_new_list();
  for (GList* item = cookies; item != nullptr; item = item->next) {
    FlValue* entry = fl_value_new_map();
    const char* name = api.cookie_name(item->data);
    const char* value = api.cookie_value(item->data);
    fl_value_set_string_take(entry, "name",
                             fl_value_new_string(name != nullptr ? name : ""));
    fl_value_set_string_take(entry, "value",
                             fl_value_new_string(value != nullptr ? value : ""));
    fl_value_append_take(list, entry);
    api.cookie_free(item->data);
  }
  g_list_free(cookies);
  if (error != nullptr) g_error_free(error);
  g_autoptr(FlMethodResponse) response =
      FL_METHOD_RESPONSE(fl_method_success_response_new(list));
  fl_method_call_respond(call, response, nullptr);
  g_object_unref(call);
}

void method_call_cb(FlMethodChannel*, FlMethodCall* method_call, gpointer) {
  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args = fl_method_call_get_args(method_call);

  if (strcmp(method, "evaluate") == 0) {
    Browser* browser = browser_arg(args);
    const gchar* script = string_arg(args, "script");
    if (browser == nullptr || script == nullptr) {
      g_autoptr(FlMethodResponse) r = error_response("BAD_ARGS", "id/script");
      fl_method_call_respond(method_call, r, nullptr);
      return;
    }
    api.evaluate(browser->web_view, script, -1, nullptr, nullptr, nullptr,
                 on_evaluated, g_object_ref(method_call));
    return;
  }
  if (strcmp(method, "getCookies") == 0) {
    const gchar* url = string_arg(args, "url");
    if (!load_api() || url == nullptr) {
      g_autoptr(FlMethodResponse) r =
          error_response("UNAVAILABLE", "WebKit oder url fehlt");
      fl_method_call_respond(method_call, r, nullptr);
      return;
    }
    gpointer manager = api.get_cookie_manager(api.context_get_default());
    api.get_cookies(manager, url, nullptr, on_cookies,
                    g_object_ref(method_call));
    return;
  }

  g_autoptr(FlMethodResponse) response = nullptr;
  if (strcmp(method, "create") == 0) {
    response = create_browser(args);
  } else if (strcmp(method, "loadUrl") == 0) {
    response = load_url(args);
  } else if (strcmp(method, "dispose") == 0) {
    response = dispose_browser(args);
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  fl_method_call_respond(method_call, response, nullptr);
}

}  // namespace

void web_browser_register(FlView* view) {
  FlEngine* engine = fl_view_get_engine(view);
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  channel = fl_method_channel_new(fl_engine_get_binary_messenger(engine),
                                  "better_stundenplan/browser",
                                  FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, method_call_cb, nullptr,
                                            nullptr);
}
