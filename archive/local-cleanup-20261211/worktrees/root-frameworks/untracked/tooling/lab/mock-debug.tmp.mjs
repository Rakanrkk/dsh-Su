import http from "node:http";
const s=http.createServer((q,r)=>{console.log({url:q.url,rawHeaders:q.rawHeaders});r.writeHead(200);r.end();setTimeout(()=>s.close(),10)});
const port=0;
s.listen(port,"127.0.0.1",()=>{
  const p=s.address().port;
  const req=http.request({host:"127.0.0.1",port:p,path:"/?a=1",headers:{host:"h:1"}});
  req.on("error",e=>{console.error(e);process.exit(1)});
  req.end();
});
