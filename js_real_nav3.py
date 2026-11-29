import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_type(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing F6...')
send_key('f6')
time.sleep(1)

print('Typing payload...')
send_type('javascript:window.location.href="https://play.google.com/console/u/0/developers/6394391061293724316/app/4973422719717565409/subscriptions/s/yearly/base-plans/b/yearly-plan";void(0);')
time.sleep(2)

print('Pressing enter...')
send_key('enter')
time.sleep(5)
