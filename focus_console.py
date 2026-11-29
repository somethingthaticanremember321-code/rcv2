import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking Console tab (1168, 88)...')
click(1168, 88)
time.sleep(1)

print('Clicking Console input area (1168, 160)...')
click(1168, 160)
time.sleep(1)
