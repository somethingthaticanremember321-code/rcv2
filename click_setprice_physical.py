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

print('Focusing Chrome...')
click(500, 500)
time.sleep(1)

print('Clicking Set price button on blue bar (1850, 980)...')
click(1850, 980)
time.sleep(2)

print('Typing 2.99...')
type_text('2.99')
time.sleep(1)

print('Clicking Apply (pressing Enter)...')
send_key('enter')
time.sleep(2)
