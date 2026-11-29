import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': int(x), 'y': int(y)}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking middle of screen to dismiss dropdowns...')
click(768, 432)
time.sleep(1)

print('Pressing F12 to close DevTools...')
send_key('f12')
time.sleep(2)

print('Pressing F5 to refresh...')
send_key('f5')
time.sleep(5)
