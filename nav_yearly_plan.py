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

print('Clicking address bar...')
click(400, 65)
time.sleep(1)

# Escape to close dropdown if any
send_key('esc')
time.sleep(0.5)

print('Focusing address bar again...')
click(400, 65)
time.sleep(0.5)

url = 'https://play.google.com/console/u/0/developers/6394391061293724316/app/4973422719717565409/subscriptions/s/yearly/base-plans/yearly-plan'
type_text(url)
time.sleep(1)

send_key('enter')
time.sleep(4)
