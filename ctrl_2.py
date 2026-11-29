import pyautogui
import time
import ctypes

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

print('Pressing Ctrl+2...')
pyautogui.hotkey('ctrl', '2')
time.sleep(1)

print('Refreshing page just in case...')
pyautogui.press('f5')
time.sleep(5)
