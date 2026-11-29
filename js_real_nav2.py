import urllib.request
import json
import time
import pyperclip

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_type(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking URL bar...')
click(500, 50)
time.sleep(1)

print('Typing javascript: ...')
send_type('javascript:')
time.sleep(1)

# I can't use ctrl+v easily if hotkey doesn't exist, but I can use send_type for the whole JS string!
js_code = "window.location.href='https://play.google.com/console/u/0/developers/6394391061293724316/app/4973422719717565409/subscriptions/s/yearly/base-plans/b/yearly-plan';void(0);"
print('Typing payload...')
send_type(js_code)
time.sleep(2)

print('Pressing enter...')
send_key('enter')
time.sleep(5)
