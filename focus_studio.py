import win32gui
import win32com.client
import time

def window_enum_handler(hwnd, resultList):
    if win32gui.IsWindowVisible(hwnd):
        title = win32gui.GetWindowText(hwnd)
        if 'Android Studio' in title:
            resultList.append((hwnd, title))

windows = []
win32gui.EnumWindows(window_enum_handler, windows)

if windows:
    print(f"Found Android Studio: {windows[0][1]}")
    shell = win32com.client.Dispatch("WScript.Shell")
    shell.AppActivate(windows[0][1])
else:
    print("Android Studio not found")
