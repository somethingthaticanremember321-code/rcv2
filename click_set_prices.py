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

print('Pressing Ctrl+F to find Set prices...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
for _ in range(20): send_key('backspace')
pyautogui.typewrite('Set prices')
time.sleep(1)
send_key('enter')
time.sleep(0.5)
send_key('esc')
time.sleep(0.5)

print('Pressing Enter to click Set prices...')
send_key('enter')
time.sleep(3)
