import ctypes
import pyautogui
import time

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    print('Failed to set DPI awareness:', e)

pyautogui.FAILSAFE = False

print('Clicking Set price button (1860, 920)...')
pyautogui.click(1860, 920)
time.sleep(3)
