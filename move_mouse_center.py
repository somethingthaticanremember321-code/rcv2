import urllib.request
import json
import time

def move(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/move', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Moving mouse to center (768, 432)...')
move(768, 432)
time.sleep(1)
