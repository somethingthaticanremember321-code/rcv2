import ctypes
import pyautogui
import time

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

print('Clicking center to focus window...')
pyautogui.click(960, 540)
time.sleep(0.5)

print('Clicking Set price button (1860, 920)...')
pyautogui.click(1860, 920)
time.sleep(0.5)
pyautogui.click(1860, 920) # Double click just in case
time.sleep(3)
