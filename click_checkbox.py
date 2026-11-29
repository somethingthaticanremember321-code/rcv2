import pyautogui
import time
import ctypes

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

print('Clicking checkbox at 750, 460...')
pyautogui.click(750, 460)
time.sleep(2)
