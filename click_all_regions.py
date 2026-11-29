import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking All regions at 240, 485...')
click(240, 485)
time.sleep(1)

print('Pressing Esc...')
send_key('esc')
time.sleep(1)

print('Tabbing...')
send_key('tab')
time.sleep(1)

print('Typing Morocco...')
for char in 'Morocco':
    send_key(char)
    time.sleep(0.1)

time.sleep(1)
