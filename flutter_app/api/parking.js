const PARK=/한강|난지|망원|여의도|반포|뚝섬|잠원|잠실|광나루|이촌|양화|강서/;
const PORTAL='https://www.ihangangpark.kr/parking/region/region12';
const REGIONS=['강서','난지','망원','이촌','뚝섬','광나루','양화','여의도','반포','잠원','잠실'];
const numeric=(v)=>v===null||v===undefined||String(v).trim()===''||!Number.isFinite(Number(String(v).replace(/,/g,'')))?null:Number(String(v).replace(/,/g,''));
const integer=v=>{const n=numeric(v);return n!==null&&Number.isInteger(n)&&n>=0?n:null;};
const clean=s=>s.replace(/<[^>]+>/g,' ').replace(/&nbsp;|&#160;/gi,' ').replace(/\s+/g,' ').trim();
function normalize(r){
 const name=String(r.PKLT_NM??r.PARKING_NAME??'');
 if(!PARK.test(name)||!name.includes('한강'))return null;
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
   return {id:'portal-'+region,name:region+' 한강공원 주차장',address:region+' 한강공원 지구 합계',capacity,occupied:available!==null&&available<=capacity?capacity-available:null,fee:null,minutes:null,lat:null,lng:null,updated:timestamp,source:'미래한강본부 통합주차포털',region};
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
async function portal(){
 try{
  const r=await fetch(PORTAL,{signal:AbortSignal.timeout(9000),redirect:'follow',headers:{'User-Agent':'NanjiParking/1.0 (public parking information)'}});
  if(!r.ok)return {status:'http-'+r.status,lots:[]};
  const lots=parsePortal(await r.text());
  return {status:lots.length?'ok':'table-not-found',lots};
 }catch{return {status:'connection-failed',lots:[]};}
}
module.exports=async(req,res)=>{
 if(req.method!=='GET')return res.status(405).json({error:'Method not allowed'});
 const [official,hangang]=await Promise.all([seoul(process.env.SEOUL_PARKING_API_KEY),portal()]);
 // Regional totals have a different scope; never sum duplicate individual records.
 const lots=hangang.lots.length?hangang.lots:official.lots;
 const sources={seoul:official.status,seoulRecords:official.records??0,seoulHangang:official.lots.length,hangang:hangang.status};
 if(!lots.length)return res.status(503).json({error:'No current parking rows',sources});
 res.setHeader('Cache-Control','public, s-maxage=300, stale-while-revalidate=60');
 return res.status(200).json({source:hangang.lots.length?'미래한강본부 통합주차포털':'서울특별시 공공데이터',lots,sources,fetchedAt:new Date().toISOString()});
};
module.exports.normalize=normalize;module.exports.parsePortal=parsePortal;
