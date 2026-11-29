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

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking 750, 490...')
click(750, 490)
time.sleep(1)

print('Typing Morocco...')
# Send keys one by one using server just to be absolutely sure
for char in 'Morocco':
    send_key(char)
    time.sleep(0.1)
    
time.sleep(1)
