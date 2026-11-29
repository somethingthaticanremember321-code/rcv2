import urllib.request
import json
import time
import pyautogui

pyautogui.FAILSAFE = False

def hotkey(keys):
    pyautogui.hotkey(*keys)

def send_key(key):
    pyautogui.press(key)

print('Shift+Tabbing back to Master Plan View Subscription...')
hotkey(['shift', 'tab'])
time.sleep(1)

print('Pressing enter...')
send_key('enter')
time.sleep(4)
