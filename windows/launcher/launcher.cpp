// Better Stundenplan - Einzel-EXE fuer Windows (ohne Installer, ohne
// Admin-Rechte).
//
// Die EXE besteht aus diesem kleinen Startprogramm, an das die komplette
// Flutter-App (Ordner mit better_stundenplan.exe, DLLs und data\) angehaengt
// ist:
//
//   [Startprogramm][Datei 1][Datei 2]...[Trailer, 32 Byte]
//
//   Datei:   uint32 Pfadlaenge, Pfad (UTF-8, '/' als Trenner),
//            uint64 Groesse, Inhalt
//   Trailer: uint64 Beginn der Dateien, uint64 Pruefsumme (FNV-1a),
//            uint32 Anzahl Dateien, uint32 Formatversion, "BSTPACK1"
//
// Beim Start wird die App einmalig nach
// %LOCALAPPDATA%\BetterStundenplan\app-<Pruefsumme> entpackt und von dort
// gestartet; spaetere Starts verwenden die vorhandene Kopie. Eine neue
// Version (andere Pruefsumme) wird automatisch neu entpackt, alte Kopien
// werden entfernt.
//
// "--pack <App-Ordner> <Ziel.exe>" erzeugt die Einzel-EXE (siehe
// windows\packaging\build-portable.ps1). Rueckgabewert 0 = Erfolg.

#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>

#include <cstdint>
#include <cstring>
#include <string>
#include <vector>

namespace {

constexpr char kMagic[8] = {'B', 'S', 'T', 'P', 'A', 'C', 'K', '1'};
constexpr uint32_t kFormatVersion = 1;
constexpr const wchar_t* kAppExe = L"better_stundenplan.exe";
constexpr const wchar_t* kAppFolder = L"BetterStundenplan";
constexpr const wchar_t* kTitle = L"Better Stundenplan";
constexpr const wchar_t* kCompleteMarker = L".complete";

#pragma pack(push, 1)
struct Trailer {
  uint64_t payload_offset;
  uint64_t checksum;
  uint32_t file_count;
  uint32_t format_version;
  char magic[8];
};
#pragma pack(pop)
static_assert(sizeof(Trailer) == 32, "Trailer muss 32 Byte haben");

constexpr uint64_t kFnvOffset = 1469598103934665603ULL;
constexpr uint64_t kFnvPrime = 1099511628211ULL;

void fnv1a(uint64_t& hash, const void* data, size_t size) {
  const auto* bytes = static_cast<const unsigned char*>(data);
  for (size_t i = 0; i < size; ++i) {
    hash ^= bytes[i];
    hash *= kFnvPrime;
  }
}

// --- Kleine Datei-Hilfen ---------------------------------------------------

class File {
 public:
  explicit File(HANDLE handle) : handle_(handle) {}
  File(const File&) = delete;
  File& operator=(const File&) = delete;
  ~File() {
    if (ok()) CloseHandle(handle_);
  }
  bool ok() const { return handle_ != INVALID_HANDLE_VALUE; }
  HANDLE get() const { return handle_; }

  bool read(void* buffer, size_t size) {
    auto* out = static_cast<char*>(buffer);
    while (size > 0) {
      DWORD chunk = size > 0x40000000 ? 0x40000000 : static_cast<DWORD>(size);
      DWORD done = 0;
      if (!ReadFile(handle_, out, chunk, &done, nullptr) || done == 0) {
        return false;
      }
      out += done;
      size -= done;
    }
    return true;
  }

  bool write(const void* buffer, size_t size) {
    const auto* in = static_cast<const char*>(buffer);
    while (size > 0) {
      DWORD chunk = size > 0x40000000 ? 0x40000000 : static_cast<DWORD>(size);
      DWORD done = 0;
      if (!WriteFile(handle_, in, chunk, &done, nullptr) || done == 0) {
        return false;
      }
      in += done;
      size -= done;
    }
    return true;
  }

  bool seek(int64_t offset, DWORD method) {
    LARGE_INTEGER distance;
    distance.QuadPart = offset;
    return SetFilePointerEx(handle_, distance, nullptr, method) != 0;
  }

  int64_t size() {
    LARGE_INTEGER result;
    return GetFileSizeEx(handle_, &result) ? result.QuadPart : -1;
  }

 private:
  HANDLE handle_;
};

File open_read(const std::wstring& path) {
  return File(CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr,
                          OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr));
}

File open_write(const std::wstring& path, DWORD disposition) {
  return File(CreateFileW(path.c_str(), GENERIC_WRITE, 0, nullptr, disposition,
                          FILE_ATTRIBUTE_NORMAL, nullptr));
}

std::wstring own_path() {
  std::wstring path(MAX_PATH, L'\0');
  for (;;) {
    DWORD length = GetModuleFileNameW(nullptr, &path[0],
                                      static_cast<DWORD>(path.size()));
    if (length == 0) return L"";
    if (length < path.size()) {
      path.resize(length);
      return path;
    }
    path.resize(path.size() * 2);
  }
}

bool exists(const std::wstring& path) {
  return GetFileAttributesW(path.c_str()) != INVALID_FILE_ATTRIBUTES;
}

bool is_directory(const std::wstring& path) {
  DWORD attributes = GetFileAttributesW(path.c_str());
  return attributes != INVALID_FILE_ATTRIBUTES &&
         (attributes & FILE_ATTRIBUTE_DIRECTORY);
}

// Legt einen Ordner samt fehlender Elternordner an.
bool make_dirs(const std::wstring& path) {
  if (path.empty() || is_directory(path)) return true;
  size_t slash = path.find_last_of(L"\\/");
  if (slash != std::wstring::npos && slash > 0 &&
      !make_dirs(path.substr(0, slash))) {
    return false;
  }
  return CreateDirectoryW(path.c_str(), nullptr) ||
         GetLastError() == ERROR_ALREADY_EXISTS;
}

// Loescht einen Ordner rekursiv. Fehler (z. B. Datei in Benutzung) werden
// ignoriert.
void remove_tree(const std::wstring& path) {
  WIN32_FIND_DATAW entry;
  HANDLE find = FindFirstFileW((path + L"\\*").c_str(), &entry);
  if (find != INVALID_HANDLE_VALUE) {
    do {
      std::wstring name = entry.cFileName;
      if (name == L"." || name == L"..") continue;
      std::wstring child = path + L"\\" + name;
      if (entry.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) {
        remove_tree(child);
      } else {
        SetFileAttributesW(child.c_str(), FILE_ATTRIBUTE_NORMAL);
        DeleteFileW(child.c_str());
      }
    } while (FindNextFileW(find, &entry));
    FindClose(find);
  }
  RemoveDirectoryW(path.c_str());
}

std::string to_utf8(const std::wstring& text) {
  if (text.empty()) return std::string();
  int size = WideCharToMultiByte(CP_UTF8, 0, text.c_str(),
                                 static_cast<int>(text.size()), nullptr, 0,
                                 nullptr, nullptr);
  std::string result(size, '\0');
  WideCharToMultiByte(CP_UTF8, 0, text.c_str(), static_cast<int>(text.size()),
                      &result[0], size, nullptr, nullptr);
  return result;
}

std::wstring from_utf8(const std::string& text) {
  if (text.empty()) return std::wstring();
  int size = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text.c_str(),
                                 static_cast<int>(text.size()), nullptr, 0);
  if (size <= 0) return std::wstring();
  std::wstring result(size, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.c_str(), static_cast<int>(text.size()),
                      &result[0], size);
  return result;
}

// Nur einfache relative Pfade: keine Laufwerke, kein "..", kein fuehrender
// Trenner. Schuetzt davor, ausserhalb des Zielordners zu schreiben.
bool safe_relative_path(const std::wstring& path) {
  if (path.empty() || path.size() > 1024) return false;
  if (path[0] == L'/' || path[0] == L'\\') return false;
  if (path.find(L':') != std::wstring::npos) return false;
  size_t start = 0;
  while (start <= path.size()) {
    size_t end = path.find_first_of(L"/\\", start);
    std::wstring part = path.substr(
        start, end == std::wstring::npos ? std::wstring::npos : end - start);
    if (part.empty() || part == L"." || part == L"..") return false;
    if (end == std::wstring::npos) break;
    start = end + 1;
  }
  return true;
}

bool copy_bytes(File& from, File& to, uint64_t size, uint64_t* hash) {
  std::vector<char> buffer(1 << 20);
  while (size > 0) {
    size_t chunk = size < buffer.size() ? static_cast<size_t>(size)
                                        : buffer.size();
    if (!from.read(buffer.data(), chunk)) return false;
    if (hash != nullptr) fnv1a(*hash, buffer.data(), chunk);
    if (!to.write(buffer.data(), chunk)) return false;
    size -= chunk;
  }
  return true;
}

// --- Packen -----------------------------------------------------------------

void collect_files(const std::wstring& root, const std::wstring& relative,
                   std::vector<std::wstring>& out) {
  std::wstring folder = relative.empty() ? root : root + L"\\" + relative;
  WIN32_FIND_DATAW entry;
  HANDLE find = FindFirstFileW((folder + L"\\*").c_str(), &entry);
  if (find == INVALID_HANDLE_VALUE) return;
  do {
    std::wstring name = entry.cFileName;
    if (name == L"." || name == L"..") continue;
    std::wstring child = relative.empty() ? name : relative + L"\\" + name;
    if (entry.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) {
      collect_files(root, child, out);
    } else {
      out.push_back(child);
    }
  } while (FindNextFileW(find, &entry));
  FindClose(find);
}

int pack(const std::wstring& app_dir, const std::wstring& target) {
  if (!exists(app_dir + L"\\" + kAppExe)) return 2;
  std::vector<std::wstring> files;
  collect_files(app_dir, L"", files);
  if (files.empty()) return 2;

  std::wstring self = own_path();
  if (!CopyFileW(self.c_str(), target.c_str(), FALSE)) return 3;
  File out(CreateFileW(target.c_str(), GENERIC_WRITE, 0, nullptr,
                       OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr));
  if (!out.ok() || !out.seek(0, FILE_END)) return 3;
  int64_t payload_offset = out.size();
  if (payload_offset <= 0) return 3;

  uint64_t hash = kFnvOffset;
  for (const auto& relative : files) {
    std::wstring normalized = relative;
    for (auto& c : normalized) {
      if (c == L'\\') c = L'/';
    }
    std::string path = to_utf8(normalized);
    File in = open_read(app_dir + L"\\" + relative);
    if (!in.ok()) return 4;
    int64_t size = in.size();
    if (size < 0) return 4;
    auto path_length = static_cast<uint32_t>(path.size());
    auto file_size = static_cast<uint64_t>(size);
    fnv1a(hash, path.data(), path.size());
    if (!out.write(&path_length, sizeof(path_length)) ||
        !out.write(path.data(), path.size()) ||
        !out.write(&file_size, sizeof(file_size)) ||
        !copy_bytes(in, out, file_size, &hash)) {
      return 5;
    }
  }

  Trailer trailer{};
  trailer.payload_offset = static_cast<uint64_t>(payload_offset);
  trailer.checksum = hash;
  trailer.file_count = static_cast<uint32_t>(files.size());
  trailer.format_version = kFormatVersion;
  std::memcpy(trailer.magic, kMagic, sizeof(kMagic));
  return out.write(&trailer, sizeof(trailer)) ? 0 : 5;
}

// --- Entpacken und starten --------------------------------------------------

void fail(const wchar_t* message) {
  MessageBoxW(nullptr, message, kTitle, MB_OK | MB_ICONERROR);
}

std::wstring local_app_data() {
  PWSTR path = nullptr;
  std::wstring result;
  if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr,
                                     &path))) {
    result = path;
  }
  CoTaskMemFree(path);
  return result;
}

std::wstring hex(uint64_t value) {
  wchar_t buffer[17];
  for (int i = 15; i >= 0; --i) {
    buffer[i] = L"0123456789abcdef"[value & 0xF];
    value >>= 4;
  }
  buffer[16] = L'\0';
  return buffer;
}

bool extract(File& self, const Trailer& trailer, const std::wstring& target) {
  if (!self.seek(static_cast<int64_t>(trailer.payload_offset), FILE_BEGIN)) {
    return false;
  }
  uint64_t hash = kFnvOffset;
  for (uint32_t i = 0; i < trailer.file_count; ++i) {
    uint32_t path_length = 0;
    if (!self.read(&path_length, sizeof(path_length)) || path_length == 0 ||
        path_length > 4096) {
      return false;
    }
    std::string path(path_length, '\0');
    uint64_t size = 0;
    if (!self.read(&path[0], path_length) || !self.read(&size, sizeof(size))) {
      return false;
    }
    fnv1a(hash, path.data(), path.size());
    std::wstring relative = from_utf8(path);
    if (!safe_relative_path(relative)) return false;
    for (auto& c : relative) {
      if (c == L'/') c = L'\\';
    }
    std::wstring destination = target + L"\\" + relative;
    size_t slash = destination.find_last_of(L'\\');
    if (!make_dirs(destination.substr(0, slash))) return false;
    File out = open_write(destination, CREATE_ALWAYS);
    if (!out.ok() || !copy_bytes(self, out, size, &hash)) return false;
  }
  // Beschaedigte oder abgeschnittene Datei erkennen.
  return hash == trailer.checksum;
}

int launch(const std::wstring& app_dir) {
  std::wstring exe = app_dir + L"\\" + kAppExe;
  // Eigene Befehlszeilen-Argumente an die App weitergeben.
  std::wstring command = L"\"" + exe + L"\"";
  int argc = 0;
  LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
  if (argv != nullptr) {
    for (int i = 1; i < argc; ++i) {
      command += L" \"";
      command += argv[i];
      command += L"\"";
    }
    LocalFree(argv);
  }
  STARTUPINFOW startup{};
  startup.cb = sizeof(startup);
  PROCESS_INFORMATION process{};
  std::vector<wchar_t> buffer(command.begin(), command.end());
  buffer.push_back(L'\0');
  if (!CreateProcessW(exe.c_str(), buffer.data(), nullptr, nullptr, FALSE, 0,
                      nullptr, app_dir.c_str(), &startup, &process)) {
    fail(L"Die App konnte nicht gestartet werden.");
    return 1;
  }
  CloseHandle(process.hThread);
  CloseHandle(process.hProcess);
  return 0;
}

// Entfernt Kopien aelterer Versionen; in Benutzung befindliche bleiben.
void remove_old_copies(const std::wstring& base, const std::wstring& keep) {
  WIN32_FIND_DATAW entry;
  HANDLE find = FindFirstFileW((base + L"\\*").c_str(), &entry);
  if (find == INVALID_HANDLE_VALUE) return;
  std::vector<std::wstring> old;
  FILETIME now_time;
  GetSystemTimeAsFileTime(&now_time);
  ULARGE_INTEGER now;
  now.LowPart = now_time.dwLowDateTime;
  now.HighPart = now_time.dwHighDateTime;
  constexpr uint64_t kOneDay = 24ULL * 60 * 60 * 10000000;  // 100-ns-Schritte
  do {
    std::wstring name = entry.cFileName;
    if (!(entry.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) continue;
    bool app_copy = name.rfind(L"app-", 0) == 0;
    // Unfertige Ordner nur, wenn sie alt sind: Ein gleichzeitiger zweiter
    // Start koennte gerade hineinentpacken.
    ULARGE_INTEGER written;
    written.LowPart = entry.ftLastWriteTime.dwLowDateTime;
    written.HighPart = entry.ftLastWriteTime.dwHighDateTime;
    bool stale_temp = name.rfind(L"tmp-", 0) == 0 &&
                      now.QuadPart > written.QuadPart + kOneDay;
    if ((app_copy || stale_temp) && name != keep) old.push_back(name);
  } while (FindNextFileW(find, &entry));
  FindClose(find);
  for (const auto& name : old) remove_tree(base + L"\\" + name);
}

int run() {
  File self = open_read(own_path());
  Trailer trailer{};
  int64_t size = self.ok() ? self.size() : -1;
  if (size < static_cast<int64_t>(sizeof(Trailer)) ||
      !self.seek(-static_cast<int64_t>(sizeof(Trailer)), FILE_END) ||
      !self.read(&trailer, sizeof(trailer)) ||
      std::memcmp(trailer.magic, kMagic, sizeof(kMagic)) != 0 ||
      trailer.format_version != kFormatVersion ||
      trailer.payload_offset >= static_cast<uint64_t>(size)) {
    fail(L"Diese Datei ist unvollstaendig oder beschaedigt. "
         L"Bitte lade Better Stundenplan erneut herunter.");
    return 1;
  }

  std::wstring local = local_app_data();
  if (local.empty()) {
    fail(L"Der Ordner fuer App-Daten wurde nicht gefunden.");
    return 1;
  }
  std::wstring base = local + L"\\" + kAppFolder;
  std::wstring name = L"app-" + hex(trailer.checksum);
  std::wstring app_dir = base + L"\\" + name;

  if (!exists(app_dir + L"\\" + kCompleteMarker)) {
    if (!make_dirs(base)) {
      fail(L"Der Ordner fuer die App konnte nicht angelegt werden.");
      return 1;
    }
    // Erst in einen eigenen Ordner entpacken und dann umbenennen: So
    // sieht ein zweiter, gleichzeitiger Start nie eine halbe Kopie.
    std::wstring temp = base + L"\\tmp-" + std::to_wstring(GetCurrentProcessId()) +
                        L"-" + std::to_wstring(GetTickCount64());
    remove_tree(temp);
    bool ok = make_dirs(temp) && extract(self, trailer, temp);
    if (ok) {
      File marker = open_write(temp + L"\\" + kCompleteMarker, CREATE_ALWAYS);
      ok = marker.ok();
    }
    if (ok && !MoveFileExW(temp.c_str(), app_dir.c_str(), 0)) {
      // Ein anderer Start war schneller: dessen Kopie verwenden.
      ok = exists(app_dir + L"\\" + kCompleteMarker);
      remove_tree(temp);
    }
    if (!ok) {
      remove_tree(temp);
      fail(L"Die App konnte nicht entpackt werden. Ist genug Speicherplatz "
           L"frei? Sonst bitte Better Stundenplan erneut herunterladen.");
      return 1;
    }
    remove_old_copies(base, name);
  }
  return launch(app_dir);
}

}  // namespace

int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR, int) {
  int argc = 0;
  LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
  if (argv != nullptr && argc == 4 && std::wstring(argv[1]) == L"--pack") {
    int result = pack(argv[2], argv[3]);
    LocalFree(argv);
    return result;
  }
  if (argv != nullptr) LocalFree(argv);
  return run();
}
