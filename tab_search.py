import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking 250, 430...')
click(250, 430)
time.sleep(1)

print('Tabbing...')
for i in range(5):
    send_key('tab')
    time.sleep(0.5)

print('Typing Morocco...')
for char in 'Morocco':
    send_key(char)
    time.sleep(0.1)

time.sleep(1)
