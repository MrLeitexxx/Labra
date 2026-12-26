#include "flutter_window.h"

#include <commctrl.h>
#include <flutter/standard_method_codec.h>
#include <shellapi.h>

#include <optional>

#include "flutter/generated_plugin_registrant.h"
#include "utils.h"

namespace {

// The view covers the whole window, so files are dropped on the view. This
// passes them on to the window.
LRESULT CALLBACK PassOnFiles(HWND window, UINT message, WPARAM wparam,
                             LPARAM lparam, UINT_PTR id, DWORD_PTR parent) {
  if (message == WM_DROPFILES) {
    return ::SendMessage(reinterpret_cast<HWND>(parent), message, wparam,
                         lparam);
  }
  if (message == WM_NCDESTROY) {
    ::RemoveWindowSubclass(window, PassOnFiles, id);
  }
  return ::DefSubclassProc(window, message, wparam, lparam);
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  files_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "labra/files",
          &flutter::StandardMethodCodec::GetInstance());
  HWND view = flutter_controller_->view()->GetNativeWindow();
  ::SetWindowSubclass(view, PassOnFiles, 1,
                      reinterpret_cast<DWORD_PTR>(GetHandle()));
  ::DragAcceptFiles(view, TRUE);
  ::DragAcceptFiles(GetHandle(), TRUE);

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OpenFile(const std::wstring& path) {
  if (!files_channel_ || path.empty()) {
    return;
  }
  files_channel_->InvokeMethod(
      "open", std::make_unique<flutter::EncodableValue>(
                  Utf8FromUtf16(path.c_str())));
  // The user may still look at the window that the file came from.
  if (::IsIconic(GetHandle())) {
    ::ShowWindow(GetHandle(), SW_RESTORE);
  }
  ::SetForegroundWindow(GetHandle());
}

void FlutterWindow::OnDestroy() {
  files_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
    case WM_DROPFILES: {
      // Only the first one, since the app shows one chart at a time.
      HDROP drop = reinterpret_cast<HDROP>(wparam);
      std::wstring path(::DragQueryFile(drop, 0, nullptr, 0), L'\0');
      ::DragQueryFile(drop, 0, path.data(),
                      static_cast<UINT>(path.size()) + 1);
      ::DragFinish(drop);
      OpenFile(path);
      return 0;
    }
    case WM_COPYDATA: {
      const auto* data = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
      if (data == nullptr || data->dwData != kOpenFileMessage) {
        break;
      }
      const auto* text = static_cast<const wchar_t*>(data->lpData);
      OpenFile(std::wstring(text, data->cbData / sizeof(wchar_t)));
      return TRUE;
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
