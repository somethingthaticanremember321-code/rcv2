import pyautogui
import time
import pyperclip
import urllib.request
import json

pyautogui.FAILSAFE = False

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Focusing URL bar...')
pyautogui.hotkey('ctrl', 'l')
time.sleep(1)
send_key('backspace')
time.sleep(0.5)
pyautogui.write('javascript:', interval=0.05)
time.sleep(0.5)

js_code = "window.location.href = 'https://play.google.com/console/u/0/developers/6394391061293724316/app/4973422719717565409/subscriptions/s/yearly/base-plans/b/yearly-plan'; void(0);"
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
send_key('enter')
time.sleep(5)
