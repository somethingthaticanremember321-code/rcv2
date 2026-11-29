import pyautogui
import time
import ctypes

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

print('Clicking Play Console tab...')
pyautogui.click(300, 20)
time.sleep(1)

print('Refreshing page just in case...')
pyautogui.press('f5')
time.sleep(5)
