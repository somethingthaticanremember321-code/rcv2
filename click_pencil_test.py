import urllib.request
import json
import time

def move(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/move', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click():
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Moving to pencil icon...')
move(465, 820)
time.sleep(1)
print('Clicking...')
click()
time.sleep(2)
