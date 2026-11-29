import pyautogui
import time
import ctypes

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

print('Clicking Apply exactly at 1140, 830...')
pyautogui.click(1140, 830)
time.sleep(3)
