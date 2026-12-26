#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>
#include <string>

#include "win32_window.h"

constexpr wchar_t kWindowTitle[] = L"Labra";

// What another window of the app sends with WM_COPYDATA: the path of a file to
// open, as UTF-16.
constexpr ULONG_PTR kOpenFileMessage = 0x4c616272;

// Hosts a Flutter view, and takes files that the user drops on it.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Tells the app which file to open. See incoming_files.dart.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      files_channel_;

  void OpenFile(const std::wstring& path);
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
