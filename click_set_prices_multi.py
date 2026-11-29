import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking Set prices in multiple spots...')
for y in range(890, 940, 10):
    click(1680, y)
    time.sleep(0.5)

time.sleep(2)
