import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    for char in text:
        send_key(char)
        time.sleep(0.05)

print('Clicking Search box at 1450, 880...')
click(1450, 880)
time.sleep(1)

print('Typing Morocco...')
type_text('Morocco')
time.sleep(2)
