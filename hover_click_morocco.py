import urllib.request
import json
import time

def move(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/move', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Hovering over Morocco price (360, 436)...')
try:
    move(360, 436)
except Exception as e:
    print(f'Move failed: {e}. Clicking directly.')

time.sleep(1)

print('Clicking (390, 436)...')
click(390, 436)
time.sleep(2)

print('Pressing Enter...')
req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': 'enter'}).encode(), headers={'Content-Type': 'application/json'})
urllib.request.urlopen(req)
time.sleep(2)
