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

print('Clicking 960, 500...')
pyautogui.click(960, 500)
time.sleep(1)

print('Pressing Page Down...')
for _ in range(5):
    send_key('pagedown')
    time.sleep(0.5)
