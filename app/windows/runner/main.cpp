#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <shellapi.h>
#include <windows.h>

#include <string>

#include "flutter_window.h"
#include "utils.h"

namespace {

// If the user opens a file while the app is already running, it goes there.
// Returns whether that worked.
bool PassToRunningApp() {
  int count = 0;
  wchar_t** arguments = ::CommandLineToArgvW(::GetCommandLineW(), &count);
  if (arguments == nullptr) {
    return false;
  }
  std::wstring file = count == 2 ? arguments[1] : L"";
  ::LocalFree(arguments);
  if (file.empty() || ::GetFileAttributesW(file.c_str()) ==
                          INVALID_FILE_ATTRIBUTES) {
    return false;
  }
  // The other one may run in another folder.
  std::wstring path(::GetFullPathNameW(file.c_str(), 0, nullptr, nullptr),
                    L'\0');
  path.resize(::GetFullPathNameW(file.c_str(), static_cast<DWORD>(path.size()),
                                 path.data(), nullptr));
  HWND window = ::FindWindowW(kWindowClassName, kWindowTitle);
  if (window == nullptr || path.empty()) {
    return false;
  }
  DWORD process = 0;
  ::GetWindowThreadProcessId(window, &process);
  // Otherwise Windows doesn't let it come to the front.
  ::AllowSetForegroundWindow(process);
  COPYDATASTRUCT data = {
      kOpenFileMessage,
      static_cast<DWORD>(path.size() * sizeof(wchar_t)),
      path.data(),
  };
  DWORD_PTR result = 0;
  return ::SendMessageTimeoutW(window, WM_COPYDATA, 0,
                               reinterpret_cast<LPARAM>(&data),
                               SMTO_ABORTIFHUNG, 5000, &result) != 0 &&
         result == TRUE;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  if (PassToRunningApp()) {
    return EXIT_SUCCESS;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(kWindowTitle, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
