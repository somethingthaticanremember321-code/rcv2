import pyautogui
import time
import urllib.request
import json

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Refreshing...')
send_key('f5')
time.sleep(6)

print('Finding Manage country...')
send_key('f3')
time.sleep(0.5)
for _ in range(20): send_key('backspace')
time.sleep(0.2)
type_text('Manage country')
time.sleep(1)
send_key('esc')
time.sleep(0.5)
send_key('enter') # Open modal
time.sleep(3)

print('Tabbing to search box (3 tabs)...')
for _ in range(3):
    send_key('tab')
    time.sleep(0.5)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']
for country in countries:
    print(f'Typing {country}...')
    type_text(country)
    time.sleep(2)
    
    print('Tabbing to checkbox and checking...')
    send_key('tab')
    time.sleep(0.5)
    send_key('space')
    time.sleep(1)
    
    print('Shift-Tabbing back to search box and clearing...')
    # Using pyautogui for hotkey shift-tab
    pyautogui.hotkey('shift', 'tab')
    time.sleep(0.5)
    for _ in range(20): send_key('backspace')
    time.sleep(1)

print('Clicking Apply via F3...')
send_key('f3')
time.sleep(0.5)
for _ in range(20): send_key('backspace')
time.sleep(0.2)
type_text('Apply')
time.sleep(1)
send_key('esc')
time.sleep(0.5)
send_key('enter')
time.sleep(3)
