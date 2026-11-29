import pyautogui
import time
import ctypes

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

print('Clicking Apply coordinates...')
pyautogui.click(1160, 700)
time.sleep(0.5)
pyautogui.click(1180, 700)
time.sleep(0.5)
pyautogui.click(1200, 700)
time.sleep(0.5)
pyautogui.click(1150, 690)
time.sleep(0.5)
pyautogui.click(1180, 690)
time.sleep(3)
