import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Pressing Ctrl+2...')
send_key('ctrl+2') # Server needs to handle combo? 
# Wait, my server only takes single keys! 
# Let's click the tab instead!
def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking tab at 300, 20...')
click(300, 20)
time.sleep(1)
