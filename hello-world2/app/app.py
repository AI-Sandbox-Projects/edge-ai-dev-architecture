#!/usr/bin/env python3
from flask import Flask
import os
import socket

app = Flask(__name__)

@app.route('/')
def hello():
    hostname = socket.gethostname()
    return f'Hello World2 from Kubernetes! Running on pod: {hostname}\n'

@app.route('/health')
def health():
    return {'status': 'healthy', 'version': '2.0'}, 200

@app.route('/info')
def info():
    return {
        'app': 'Hello World2',
        'version': '2.0',
        'hostname': socket.gethostname(),
        'namespace': os.environ.get('NAMESPACE', 'default')
    }, 200

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    app.run(host='0.0.0.0', port=port, debug=False)
