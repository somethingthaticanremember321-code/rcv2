import pyautogui
import time
import urllib.request
import json
import ctypes

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Scrolling down to make sure table is visible...')
pyautogui.click(960, 540)
for _ in range(5):
    pyautogui.scroll(-500)
    time.sleep(0.1)
time.sleep(1)

print('Clicking search box...')
# In holy_grail_result.jpg, search box is at 1300, 880
pyautogui.click(1300, 880)
time.sleep(1)

print('Typing Morocco...')
pyautogui.typewrite('Morocco')
time.sleep(2)

print('Tabbing to checkbox and checking...')
send_key('tab')
time.sleep(0.5)
send_key('space')
time.sleep(2)

print('Shift-Tabbing back to search box and clearing...')
pyautogui.hotkey('shift', 'tab')
time.sleep(0.5)
for _ in range(20): send_key('backspace')
time.sleep(1)
