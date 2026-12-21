const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');

const root = path.resolve(__dirname, '../build/web');
const port = Number(process.argv[2] || 8327);
const mime = {
  '.html':'text/html', '.js':'text/javascript', '.wasm':'application/wasm',
  '.json':'application/json', '.png':'image/png', '.wav':'audio/wav',
  '.ttf':'font/ttf', '.otf':'font/otf', '.css':'text/css'
};
http.createServer((req,res)=>{
  let file;
  try {
    const url = new URL(req.url,'http://localhost');
    file = path.resolve(root,'.'+decodeURIComponent(url.pathname==='/'?'/index.html':url.pathname));
  } catch {return res.writeHead(400).end();}
  if(!file.startsWith(root+path.sep))return res.writeHead(403).end();
  fs.readFile(file,(err,data)=>{
    if(err)return res.writeHead(404).end();
    res.writeHead(200,{'Content-Type':mime[path.extname(file)]||'application/octet-stream','Cache-Control':'no-cache'});
    res.end(data);
  });
}).listen(port,'127.0.0.1',()=>console.log('Greenlight Getaway available at http://127.0.0.1:'+port));
