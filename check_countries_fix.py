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

print('Clicking tab at 450, 20...')
click(450, 20)
time.sleep(1)

print('Focusing...')
click(960, 500)
time.sleep(1)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']

for country in countries:
    print(f'Searching for {country}...')
    pyautogui.hotkey('ctrl', 'f')
    time.sleep(0.5)
    for _ in range(20): send_key('backspace')
    pyautogui.typewrite(country)
    time.sleep(1)
    
    # Grab screen while Ctrl+F is still open!
    # That way we don't accidentally close it before we grab.
    img = grab_screen()
    arr = np.array(img)
    
    found = False
    for y in range(200, arr.shape[0]):
        for x in range(0, arr.shape[1]):
            r, g, b = arr[y, x]
            if r > 220 and 100 < g < 180 and b < 50: # More strict orange
                print(f'Found {country} highlight at {x}, {y}')
                # Click checkbox 115 pixels to the left of the highlight
                # In pagedown_prices.jpg, country names start around X=350, checkboxes around X=235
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
