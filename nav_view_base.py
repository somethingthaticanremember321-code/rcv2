import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking Base plans and offers text...')
click(300, 390)
time.sleep(1)

print('Tabbing...')
for i in range(5):
    send_key('tab')
    time.sleep(0.5)

print('Done tabbing. Waiting for screenshot.')
