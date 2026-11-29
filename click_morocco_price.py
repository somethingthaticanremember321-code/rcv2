import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking Morocco price (360, 436)...')
click(360, 436)
time.sleep(2)

print('Pressing Enter...')
req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': 'enter'}).encode(), headers={'Content-Type': 'application/json'})
urllib.request.urlopen(req)
time.sleep(2)
