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

print('Clicking center to focus...')
pyautogui.click(960, 540)
time.sleep(0.5)

print('Escaping any modals...')
for _ in range(5):
    send_key('esc')
    time.sleep(0.2)

print('Refreshing...')
send_key('f5')
time.sleep(6)

print('Finding All regions on MAIN PAGE...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
for _ in range(20): send_key('backspace')
time.sleep(0.2)
pyautogui.typewrite('All regions')
time.sleep(1)
send_key('esc')
time.sleep(0.5)

print('Tabbing once to main page search box...')
send_key('tab')
time.sleep(1)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']
for country in countries:
    print(f'Typing {country}...')
    pyautogui.typewrite(country)
    time.sleep(2)
    
    print('Tabbing to checkbox and checking...')
    send_key('tab')
    time.sleep(0.5)
    send_key('space')
    time.sleep(1)
    
    print('Shift-Tabbing back to search box and clearing...')
    pyautogui.hotkey('shift', 'tab')
    time.sleep(0.5)
    for _ in range(20): send_key('backspace')
    time.sleep(1)

print('Finding Set price button in blue bar...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
for _ in range(20): send_key('backspace')
time.sleep(0.2)
pyautogui.typewrite('Set price')
time.sleep(1)
# Press enter to go to second match just in case "Set prices" link is first match. 
# Usually the blue bar button is called "Set price" so it's a perfect match.
send_key('enter') 
time.sleep(0.5)
send_key('esc')
time.sleep(0.5)
send_key('enter')
time.sleep(3)
