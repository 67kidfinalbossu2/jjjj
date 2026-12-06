#!/usr/bin/env python3
"""Local preview of Winter Soul's native Roblox instance tree."""
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
from pathlib import Path
from urllib.parse import urlsplit,unquote
import subprocess,json,mimetypes,os,shutil,argparse,hashlib
ROOT=Path(__file__).resolve().parent.parent
LUNE=os.environ.get('LUNE') or shutil.which('lune')
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        path=unquote(urlsplit(self.path).path)
        file=ROOT/'preview/index.html' if path in ('/','/index.html') else (ROOT/path.lstrip('/')).resolve()
        if not file.is_relative_to(ROOT) or not file.is_file() or (path not in ('/','/index.html') and not path.startswith('/assets/')):
            self.send_error(404);return
        data=file.read_bytes();self.send_response(200)
        self.send_header('Content-Type',mimetypes.guess_type(file)[0] or 'application/octet-stream')
        self.send_header('Cache-Control','no-cache');self.end_headers();self.wfile.write(data)
    def do_POST(self):
        if self.path!='/render': self.send_error(404);return
        if self.headers.get('Origin') and self.headers['Origin']!='http://'+self.headers.get('Host',''): self.send_error(403);return
        try:
            length=int(self.headers.get('Content-Length','0'))
            if length>256000: raise ValueError('Request too large')
            req=json.loads(self.rfile.read(length))
            build=hashlib.sha256((ROOT/'WinterSoul.lua').read_bytes()+(ROOT/'Monody.lua').read_bytes()+(ROOT/'MonodyCatalog.lua').read_bytes()+(ROOT/'Launcher.lua').read_bytes()+(ROOT/'Modes.lua').read_bytes()+(ROOT/'FarmCatalog.lua').read_bytes()).hexdigest()[:12]
            if req.get('build') and req['build']!=build and any(not a.get('name') and a.get('id') for a in req.get('actions',[])): req['actions']=[]
            req['width']=max(280,min(2400,int(req.get('width',1440))))
            req['height']=max(240,min(1800,int(req.get('height',960))))
            if len(req.get('actions',[]))>500: raise ValueError('Replay the preview to start a fresh session')
            run=subprocess.run([LUNE,'run','preview/render.luau',json.dumps(req)],cwd=ROOT,capture_output=True,text=True,timeout=15)
            if run.returncode: raise ValueError(run.stderr or run.stdout)
            result=json.loads(next(s.removeprefix('WINTER_SNAPSHOT:') for s in run.stdout.splitlines() if s.startswith('WINTER_SNAPSHOT:')))
            result['build']=build
            data=json.dumps(result).encode()
            self.send_response(200);self.send_header('Content-Type','application/json');self.end_headers();self.wfile.write(data)
        except Exception as e:
            self.send_response(400);self.send_header('Content-Type','application/json');self.end_headers();self.wfile.write(json.dumps({'error':str(e)}).encode())
    def log_message(self,*_): pass
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--port',type=int,default=8768);args=p.parse_args()
    if not LUNE: raise SystemExit('Install Lune 0.10.5, or set LUNE to its executable.')
    print(f'Winter Soul: http://127.0.0.1:{args.port}/',flush=True)
    ThreadingHTTPServer(('127.0.0.1',args.port),Handler).serve_forever()
