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

# Press Home to ensure we are at top
send_key('home')
time.sleep(1)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']

for country in countries:
    print(f'Searching for {country}...')
    pyautogui.hotkey('ctrl', 'f')
    time.sleep(0.5)
    for _ in range(20): send_key('backspace')
    pyautogui.typewrite(country)
    time.sleep(1)
    
    img = grab_screen()
    arr = np.array(img)
    
    found = False
    for y in range(200, 1100): # STRICT Y RANGE
        for x in range(100, 1000): # STRICT X RANGE (Countries are on the left side)
            r, g, b = arr[y, x]
            # Chrome find highlight is orange: R > 220, G around 150, B < 50
            if r > 220 and 100 < g < 180 and b < 50:
                print(f'Found {country} highlight at {x}, {y}')
                # Click checkbox 115 pixels to the left of the highlight
                # x is around 350, so x - 115 is 235. Let's just click 235, y!
                click(235, y + 10)
                time.sleep(1)
                found = True
                break
        if found:
            break
            
    if not found:
        print(f'Could not find {country}!')
        
    send_key('esc')
    time.sleep(1)

print('Done checking countries!')
