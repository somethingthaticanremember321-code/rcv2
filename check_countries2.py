import pyautogui
import time
import urllib.request
import json
import ctypes
from PIL import Image
import numpy as np
import io

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def grab_screen():
    req = urllib.request.Request('http://127.0.0.1:8080/screenshot')
    response = urllib.request.urlopen(req)
    return Image.open(io.BytesIO(response.read()))

print('Focusing...')
click(960, 500)
time.sleep(1)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Türkiye']

for country in countries:
    print(f'Searching for {country}...')
    pyautogui.hotkey('ctrl', 'f')
    time.sleep(0.5)
    for _ in range(20): send_key('backspace')
    pyautogui.typewrite(country)
    time.sleep(1)
    send_key('esc')
    time.sleep(1)
    
    img = grab_screen()
    arr = np.array(img)
    
    found = False
    for y in range(0, arr.shape[0]):
        for x in range(0, arr.shape[1]):
            r, g, b = arr[y, x]
            if r > 200 and 100 < g < 200 and b < 100:
                print(f'Found {country} highlight at {x}, {y}')
                click(235, y + 5)
                time.sleep(1)
                found = True
                break
        if found:
            break
            
    if not found:
        print(f'Could not find {country}!')

print('Done checking countries!')
