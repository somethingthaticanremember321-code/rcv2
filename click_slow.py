import ctypes
import pyautogui
import time

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

print('Clicking Set price button slowly...')
pyautogui.moveTo(1860, 920)
time.sleep(0.5)
pyautogui.mouseDown()
time.sleep(0.1)
pyautogui.mouseUp()
time.sleep(3)
