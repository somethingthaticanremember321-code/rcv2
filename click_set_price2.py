import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking ACTUAL Set price button (1488, 736)...')
click(1488, 736)
time.sleep(3)
