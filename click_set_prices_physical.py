import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking center to focus...')
click(250, 430)
time.sleep(1)

print('Scrolling up to make sure we are at top...')
send_key('home')
time.sleep(2)

print('Clicking Set prices (880, 830)...')
click(880, 830)
time.sleep(2)

print('Pressing Page Down...')
send_key('pagedown')
time.sleep(2)
