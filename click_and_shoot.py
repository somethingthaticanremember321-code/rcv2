import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Focusing Chrome...')
click(500, 500)
time.sleep(1)

print('Clicking Set price button (1850, 1125)...')
click(1850, 1125)
time.sleep(3)

print('Taking screenshot...')
