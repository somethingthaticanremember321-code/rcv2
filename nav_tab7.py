import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking Search bar...')
click(300, 230)
time.sleep(1)

print('Tabbing 7 times to Master Plan View Subscription...')
for i in range(7):
    send_key('tab')
    time.sleep(0.5)

print('Pressing enter...')
send_key('enter')
time.sleep(4)
