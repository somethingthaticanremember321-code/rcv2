import urllib.request
import json
import time
import pyperclip

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_type(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_hotkey(keys):
    req = urllib.request.Request('http://127.0.0.1:8080/hotkey', data=json.dumps({'keys': keys}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Focusing URL bar...')
send_hotkey(['ctrl', 'l'])
time.sleep(1)
send_key('backspace')
time.sleep(0.5)

print('Typing javascript: ...')
send_type('javascript:')
time.sleep(1)

js_code = "window.location.href = 'https://play.google.com/console/u/0/developers/6394391061293724316/app/4973422719717565409/subscriptions/s/yearly/base-plans/b/yearly-plan'; void(0);"
pyperclip.copy(js_code)

print('Pasting payload...')
send_hotkey(['ctrl', 'v'])
time.sleep(1)

print('Pressing enter...')
send_key('enter')
time.sleep(5)
