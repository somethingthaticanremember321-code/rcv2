import pyautogui
import time
import urllib.request
import json
import ctypes
import shutil

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking search box...')
pyautogui.click(750, 400)
time.sleep(1)

for i in range(6):
    print(f'Tabbing {i}...')
    send_key('tab')
    time.sleep(1)
    with urllib.request.urlopen('http://127.0.0.1:8080/screenshot') as response, open(f'C:\\Users\\zyad1\\.gemini\\antigravity\\brain\\772bda82-e3f8-4596-a48d-76076251e482\\tab_{i}.jpg', 'wb') as out_file:
        shutil.copyfileobj(response, out_file)
