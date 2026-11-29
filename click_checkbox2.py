import pyautogui
import time
import ctypes

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

print('Clicking checkbox exactly at 735, 460...')
pyautogui.click(735, 460)
time.sleep(2)
