import pyautogui
import time
import ctypes

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

print('Clicking white space to focus...')
pyautogui.click(900, 300)
time.sleep(1)

print('Scrolling down aggressively...')
for _ in range(20):
    pyautogui.scroll(-1000)
    time.sleep(0.1)

time.sleep(2)
