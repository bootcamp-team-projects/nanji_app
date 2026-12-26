const https=require('node:https');
const tls=require('node:tls');
const {X509Certificate}=require('node:crypto');
const PARK=/한강|난지|망원|여의도|반포|뚝섬|잠원|잠실|광나루|이촌|양화|강서/;
const PORTAL='https://www.ihangangpark.kr/parking/region/region12';
const REGIONS=['강서','난지','망원','이촌','뚝섬','광나루','양화','여의도','반포','잠원','잠실'];
// 공식 포털 지구별 지도에 표시된 위치
const COORDS={강서:[37.585709,126.818279],난지:[37.568439,126.872548],망원:[37.5444625,126.911188],이촌:[37.515974,126.973642],뚝섬:[37.529132,127.069157],광나루:[37.548871,127.120038],양화:[37.5398791,126.9004288],여의도:[37.530916,126.926394],반포:[37.510091,126.996074],잠원:[37.5287415,127.0204708],잠실:[37.517953,127.080458]};
const numeric=(v)=>v===null||v===undefined||String(v).trim()===''||!Number.isFinite(Number(String(v).replace(/,/g,'')))?null:Number(String(v).replace(/,/g,''));
const integer=v=>{const n=numeric(v);return n!==null&&Number.isInteger(n)&&n>=0?n:null;};
const clean=s=>s.replace(/<[^>]+>/g,' ').replace(/&nbsp;|&#160;/gi,' ').replace(/\s+/g,' ').trim();
function normalize(r){
 const name=String(r.PKLT_NM??r.PARKING_NAME??'');
 if(!PARK.test(name)||!(/한강공원|난지[1-4,·~ -]*주차장|난지한강/.test(name)))return null;
 const id=String(r.PKLT_CD??r.PARKING_CODE??'');if(!id)return null;
 const capacity=integer(r.TPKCT??r.CAPACITY),candidate=integer(r.NOW_PRK_VHCL_CNT);
 const yes=['Y','1'].includes(String(r.PRK_STTS_YN??r.PRK_NOW_INFO_PVSN_YN??'').trim());
 const updated=String(r.NOW_PRK_VHCL_UPDT_TM??'');
 const occupied=yes&&updated&&capacity!==null&&candidate!==null&&candidate<=capacity?candidate:null;
 const x=numeric(r.LAT),y=numeric(r.LOT??r.LNG);const coord=x!==null&&y!==null&&x>=37&&x<=38&&y>=126&&y<=128;
 return {id:'seoul-'+id,name,address:String(r.ADDR??''),capacity,occupied,fee:integer(r.BSC_PRK_CRG??r.RATES),minutes:integer(r.BSC_PRK_HR??r.TIME_RATE),lat:coord?x:null,lng:coord?y:null,updated,source:'서울 열린데이터광장'};
}
function parsePortal(html){
 const rows=[...html.matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(r=>[...r[1].matchAll(/<t[dh]\b[^>]*>([\s\S]*?)<\/t[dh]>/gi)].map(c=>clean(c[1])));
 const header=rows.find(r=>REGIONS.every(x=>r.includes(x)));
 if(!header)return [];
 const total=rows.find(r=>r[0]?.replace(/\s/g,'').includes('총주차면')&&r.length===header.length);
 const free=rows.find(r=>r[0]?.replace(/\s/g,'').includes('주차가능대수')&&r.length===header.length);
 if(!total||!free)return [];
 const raw=clean(html);
 const timestamp=raw.match(/정보제공시간\s*([^\n]*?\d{1,2}:\d{2}(?::\d{2})?\s*(?:[AP]M)?\s*(?:KST)?)/i)?.[1]?.trim()??'';
 return REGIONS.map(region=>{
   const idx=header.indexOf(region),capacity=integer(total[idx]),available=integer(free[idx]);
   if(capacity===null||capacity<=0)return null;
   const [lat,lng]=COORDS[region];
   return {id:'portal-'+region,name:region+' 한강공원',address:region+' 한강공원 지구 합계',capacity,reported:available,occupied:available!==null&&available<=capacity?capacity-available:null,fee:null,minutes:null,lat,lng,updated:timestamp,source:'미래한강본부 통합주차포털',region};
 }).filter(Boolean);
}
async function seoul(key){
 if(!key)return {status:'not-configured',lots:[]};
 // The provider documents this HTTP endpoint. Key stays on the server; no URL is returned or logged.
 try{
  const url='http://openapi.seoul.go.kr:8088/'+encodeURIComponent(key)+'/json/GetParkingInfo/1/1000/';
  const r=await fetch(url,{signal:AbortSignal.timeout(9000),redirect:'error'});
  if(!r.ok)return {status:'http-'+r.status,lots:[]};
  const j=await r.json(), data=j.GetParkingInfo;
  if(!Array.isArray(data?.row))return {status:String(j.RESULT?.CODE??data?.RESULT?.CODE??'unexpected').replace(/[^A-Za-z0-9_-]/g,''),lots:[]};
  return {status:'ok',lots:data.row.map(normalize).filter(Boolean),records:data.row.length};
 }catch{return {status:'connection-failed',lots:[]};}
}
function parseCity(xml,area){
 const tag=(text,key)=>clean(text.match(new RegExp('<'+key+'(?:\\s[^>]*)?>([\\s\\S]*?)</'+key+'>','i'))?.[1]??'');
 const items=[...xml.matchAll(/<PRK_STTS(?:\s[^>]*)?>([\s\S]*?)<\/PRK_STTS>/gi)].map(m=>m[1]);
 let lots=[];
 for(const item of items){
  const name=tag(item,'PRK_NM'),id=tag(item,'PRK_CD');
  if(!name||!id||!(/한강공원|난지[1-4,·~ -]*주차장|난지한강/.test(name)))continue;
  const capacity=integer(tag(item,'CPCTY')),free=integer(tag(item,'CUR_PRK_CNT')),updated=tag(item,'CUR_PRK_TIME');
  const yes=['Y','1'].includes(tag(item,'CUR_PRK_YN'));
  const x=numeric(tag(item,'LAT')),y=numeric(tag(item,'LNG')),valid=x!==null&&y!==null&&x>=37&&x<=38&&y>=126&&y<=128;
  lots.push({id:'city-'+id,name,address:tag(item,'ROAD_ADDR')||tag(item,'ADDRESS'),capacity,occupied:yes&&updated&&capacity!==null&&free!==null&&free<=capacity?capacity-free:null,fee:integer(tag(item,'RATES')),minutes:integer(tag(item,'TIME_RATES')),lat:valid?x:null,lng:valid?y:null,updated,source:'서울시 실시간 도시데이터',area});
 }
 return {status:tag(xml,'CODE')||'parsed',lots};
}
async function city(key){
 if(!key)return {status:'not-configured',lots:[]};
 const areas=['난지한강공원','망원한강공원','여의도한강공원'];
 const all=await Promise.all(areas.map(async area=>{
  try{const r=await fetch('http://openapi.seoul.go.kr:8088/'+encodeURIComponent(key)+'/xml/citydata/1/5/'+encodeURIComponent(area),{signal:AbortSignal.timeout(14000),redirect:'error'});
  if(!r.ok)return {area,status:'http-'+r.status,lots:[]};
  return {area,...parseCity(await r.text(),area)};
  }catch(e){return {area,status:'connection-failed',lots:[]};}
 }));
 return {status:all.map(a=>a.area+':'+a.status).join(','),lots:[...new Map(all.flatMap(a=>a.lots).map(l=>[l.id,l])).values()]};
}
// Intermediate certificate published by Sectigo at https://crt.sh/?d=4267304690.
// Validate it against Node's built-in root store before using it for the portal connection.
const INTERMEDIATE = `-----BEGIN CERTIFICATE-----
MIIGTDCCBDSgAwIBAgIQOXpmzCdWNi4NqofKbqvjsTANBgkqhkiG9w0BAQwFADBf
MQswCQYDVQQGEwJHQjEYMBYGA1UEChMPU2VjdGlnbyBMaW1pdGVkMTYwNAYDVQQD
Ey1TZWN0aWdvIFB1YmxpYyBTZXJ2ZXIgQXV0aGVudGljYXRpb24gUm9vdCBSNDYw
HhcNMjEwMzIyMDAwMDAwWhcNMzYwMzIxMjM1OTU5WjBgMQswCQYDVQQGEwJHQjEY
MBYGA1UEChMPU2VjdGlnbyBMaW1pdGVkMTcwNQYDVQQDEy5TZWN0aWdvIFB1Ymxp
YyBTZXJ2ZXIgQXV0aGVudGljYXRpb24gQ0EgRFYgUjM2MIIBojANBgkqhkiG9w0B
AQEFAAOCAY8AMIIBigKCAYEAljZf2HIz7+SPUPQCQObZYcrxLTHYdf1ZtMRe7Yeq
RPSwygz16qJ9cAWtWNTcuICc++p8Dct7zNGxCpqmEtqifO7NvuB5dEVexXn9RFFH
12Hm+NtPRQgXIFjx6MSJcNWuVO3XGE57L1mHlcQYj+g4hny90aFh2SCZCDEVkAja
EMMfYPKuCjHuuF+bzHFb/9gV8P9+ekcHENF2nR1efGWSKwnfG5RawlkaQDpRtZTm
M64TIsv/r7cyFO4nSjs1jLdXYdz5q3a4L0NoabZfbdxVb+CUEHfB0bpulZQtH1Rv
38e/lIdP7OTTIlZh6OYL6NhxP8So0/sht/4J9mqIGxRFc0/pC8suja+wcIUna0HB
pXKfXTKpzgis+zmXDL06ASJf5E4A2/m+Hp6b84sfPAwQ766rI65mh50S0Di9E3Pn
2WcaJc+PILsBmYpgtmgWTR9eV9otfKRUBfzHUHcVgarub/XluEpRlTtZudU5xbFN
xx/DgMrXLUAPaI60fZ6wA+PTAgMBAAGjggGBMIIBfTAfBgNVHSMEGDAWgBRWc1hk
lfmSGrASKgRieaFAFYghSTAdBgNVHQ4EFgQUaMASFhgOr872h6YyV6NGUV3LBycw
DgYDVR0PAQH/BAQDAgGGMBIGA1UdEwEB/wQIMAYBAf8CAQAwHQYDVR0lBBYwFAYI
KwYBBQUHAwEGCCsGAQUFBwMCMBsGA1UdIAQUMBIwBgYEVR0gADAIBgZngQwBAgEw
VAYDVR0fBE0wSzBJoEegRYZDaHR0cDovL2NybC5zZWN0aWdvLmNvbS9TZWN0aWdv
UHVibGljU2VydmVyQXV0aGVudGljYXRpb25Sb290UjQ2LmNybDCBhAYIKwYBBQUH
AQEEeDB2ME8GCCsGAQUFBzAChkNodHRwOi8vY3J0LnNlY3RpZ28uY29tL1NlY3Rp
Z29QdWJsaWNTZXJ2ZXJBdXRoZW50aWNhdGlvblJvb3RSNDYucDdjMCMGCCsGAQUF
BzABhhdodHRwOi8vb2NzcC5zZWN0aWdvLmNvbTANBgkqhkiG9w0BAQwFAAOCAgEA
YtOC9Fy+TqECFw40IospI92kLGgoSZGPOSQXMBqmsGWZUQ7rux7cj1du6d9rD6C8
ze1B2eQjkrGkIL/OF1s7vSmgYVafsRoZd/IHUrkoQvX8FZwUsmPu7amgBfaY3g+d
q1x0jNGKb6I6Bzdl6LgMD9qxp+3i7GQOnd9J8LFSietY6Z4jUBzVoOoz8iAU84OF
h2HhAuiPw1ai0VnY38RTI+8kepGWVfGxfBWzwH9uIjeooIeaosVFvE8cmYUB4TSH
5dUyD0jHct2+8ceKEtIoFU/FfHq/mDaVnvcDCZXtIgitdMFQdMZaVehmObyhRdDD
4NQCs0gaI9AAgFj4L9QtkARzhQLNyRf87Kln+YU0lgCGr9HLg3rGO8q+Y4ppLsOd
unQZ6ZxPNGIfOApbPVf5hCe58EZwiWdHIMn9lPP6+F404y8NNugbQixBber+x536
WrZhFZLjEkhp7fFXf9r32rNPfb74X/U90Bdy4lzp3+X1ukh1BuMxA/EEhDoTOS3l
7ABvc7BYSQubQ2490OcdkIzUh3ZwDrakMVrbaTxUM2p24N6dB+ns2zptWCva6jzW
r8IWKIMxzxLPv5Kt3ePKcUdvkBU/smqujSczTzzSjIoR5QqQA6lN1ZRSnuHIWCvh
JEltkYnTAH41QJ6SAWO66GrrUESwN/cgZzL4JLEqz1Y=
-----END CERTIFICATE-----
`;
function trustedIntermediate(){
 const cert=new X509Certificate(INTERMEDIATE);
 const roots=(typeof tls.getCACertificates==='function'?tls.getCACertificates('default'):tls.rootCertificates).map(p=>new X509Certificate(p));
 if(!cert.ca||!roots.some(root=>cert.checkIssued(root)&&cert.verify(root.publicKey)))throw Error('Intermediate not trusted');
 return INTERMEDIATE;
}
async function portalHtml(url=PORTAL){
 const ca=trustedIntermediate();
 return new Promise((resolve,reject)=>{
  const req=https.get(url,{ca:[...tls.rootCertificates,ca],rejectUnauthorized:true,timeout:12000,headers:{'User-Agent':'NanjiParking/1.0 (public parking information)'}},r=>{
   if(r.statusCode!==200){r.resume();reject(Object.assign(Error('Non-200 portal'),{code:'HTTP_'+r.statusCode}));return;}
   let body='';r.setEncoding('utf8');r.on('data',c=>{body+=c;if(body.length>4_000_000)req.destroy(Error('oversize'));});r.on('end',()=>resolve(body));r.on('error',reject);
  });req.on('timeout',()=>req.destroy(Error('timeout')));req.on('error',reject);
 });
}
function parseNanji(html){
 const rows=[...html.matchAll(/<tr\b[^>]*>([\s\S]*?)<\/tr>/gi)].map(r=>[...r[1].matchAll(/<td\b[^>]*>([\s\S]*?)<\/td>/gi)].map(c=>clean(c[1])));
 const raw=clean(html), timestamp=raw.match(/정보제공시간\s*([^\n]*?\d{1,2}:\d{2}(?::\d{2})?\s*(?:[AP]M)?\s*(?:KST)?)/i)?.[1]?.trim()??'';
 const row=rows.find(r=>r.length>=5&&/^난지1[,·]2[,·]3[,·]4주차장$/.test(r[0].replace(/\s/g,'')));
 if(!row)return null;
 const capacity=integer(row[4]), free=integer(row[3]);if(capacity===null||capacity<=0)return null;
 return {id:'portal-난지',name:'난지 한강공원',address:row[1],capacity,reported:free,occupied:free!==null&&free<=capacity?capacity-free:null,fee:null,minutes:null,lat:COORDS['난지'][0],lng:COORDS['난지'][1],updated:timestamp,source:'미래한강본부 통합주차포털 난지 상세',region:'난지'};
}
async function portal(){
 const settled=await Promise.allSettled([portalHtml(),portalHtml('https://www.ihangangpark.kr/parking/region/region9')]);
 const all=settled[0],detail=settled[1];
 const lots=all.status==='fulfilled'?parsePortal(all.value):[];
 const main=detail.status==='fulfilled'?parseNanji(detail.value):null;
 if(main&&(main.reported!==null||!lots.find(l=>l.region==='난지'))){
   const i=lots.findIndex(l=>l.region==='난지');
   if(i<0)lots.push(main);else lots[i]=main;
 }
 return {status:lots.length?'ok':all.status==='rejected'?'connection-failed:'+String(all.reason?.code??all.reason?.name??'unknown').replace(/[^A-Za-z0-9_-]/g,''):'table-not-found',lots,nanjiDetail:main?{capacity:main.capacity,occupied:main.occupied,updated:main.updated}:null};
}
module.exports=async(req,res)=>{
 if(req.method!=='GET')return res.status(405).json({error:'Method not allowed'});
 const key=process.env.SEOUL_PARKING_API_KEY;
 const [official,hangang,urban]=await Promise.all([seoul(key),portal(),city(key)]);
 // Regional totals have a different scope; never sum duplicate individual records.
 const lots=[...hangang.lots,...urban.lots,...official.lots];
 const sources={seoul:official.status,seoulRecords:official.records??0,seoulHangang:official.lots.length,hangang:hangang.status,citydata:urban.status,citydataParking:urban.lots.length,nanjiDetail:hangang.nanjiDetail??null};
 if(!lots.length)return res.status(503).json({error:'No current parking rows',sources});
 res.setHeader('Cache-Control','public, s-maxage=240, stale-while-revalidate=60');
 return res.status(200).json({source:hangang.lots.length?'미래한강본부 통합주차포털':urban.lots.length?'서울시 실시간 도시데이터':'서울특별시 공공데이터',lots,sources,fetchedAt:new Date().toISOString()});
};
module.exports.normalize=normalize;module.exports.parsePortal=parsePortal;module.exports.parseCity=parseCity;module.exports.parseNanji=parseNanji;
