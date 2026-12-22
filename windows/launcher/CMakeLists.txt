# Einzel-EXE-Starter (siehe launcher.cpp). Wird von
# windows\packaging\build-portable.ps1 gebaut, nicht vom Flutter-Build.
cmake_minimum_required(VERSION 3.15)
project(better_stundenplan_launcher LANGUAGES CXX RC)

add_executable(launcher WIN32 launcher.cpp launcher.rc)
set_target_properties(launcher PROPERTIES
  CXX_STANDARD 17
  # Statische Laufzeit: Der Starter selbst braucht keine DLLs.
  MSVC_RUNTIME_LIBRARY "MultiThreaded"
)
if(MSVC)
  target_compile_options(launcher PRIVATE /utf-8 /W4)
  # Manifest kommt aus launcher.rc.
  target_link_options(launcher PRIVATE /MANIFEST:NO)
endif()
target_compile_definitions(launcher PRIVATE UNICODE _UNICODE WIN32_LEAN_AND_MEAN NOMINMAX)
target_link_libraries(launcher PRIVATE shell32 ole32 user32)
