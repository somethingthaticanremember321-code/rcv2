import pyautogui
import time
import urllib.request
import json
import ctypes
from PIL import ImageGrab
import numpy as np

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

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
    send_key('esc')
    time.sleep(1)
    
    # Grab screen and find orange highlight
    img = ImageGrab.grab()
    arr = np.array(img)
    
    found = False
    for y in range(0, arr.shape[0]):
        for x in range(0, arr.shape[1]):
            r, g, b = arr[y, x]
            # Chrome find highlight is orange: R > 200, G ~ 150, B < 50
            if r > 200 and 100 < g < 200 and b < 100:
                print(f'Found {country} highlight at {x}, {y}')
                # Click checkbox 100 pixels to the left
                # In pagedown_prices.jpg, checkboxes are ~X=235, country names are ~X=350.
                # So checkbox is roughly 115 pixels left of country name.
                # Let's click X=235!
                # Wait, if x is around 250-400, the checkbox is at X=235.
                click(235, y + 5)
                time.sleep(1)
                found = True
                break
        if found:
            break
            
    if not found:
        print(f'Could not find {country}!')

print('Done checking countries!')
