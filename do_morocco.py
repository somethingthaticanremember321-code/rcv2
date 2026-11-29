import urllib.request
import json
import time

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking Set prices (1668, 997)...')
click(1668, 997)
time.sleep(3)

print('Clicking search box (1500, 1080)...')
click(1500, 1080)
time.sleep(1)

print('Typing Morocco...')
type_text('Morocco')
time.sleep(2)

print('Tabbing to checkbox and checking...')
send_key('tab')
time.sleep(1)
send_key('space')
time.sleep(2)
