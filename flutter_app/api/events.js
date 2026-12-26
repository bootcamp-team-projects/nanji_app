// 서울 열린데이터광장 '서울시 문화행사 정보'(공공누리 1유형) 중 한강공원 행사만 전달합니다.
const PARKS={강서:[37.5857,126.8183],난지:[37.5684,126.8725],망원:[37.5445,126.9112],이촌:[37.516,126.9736],뚝섬:[37.5291,127.0692],광나루:[37.5489,127.12],양화:[37.5399,126.9004],여의도:[37.5309,126.9264],반포:[37.5101,126.9961],잠원:[37.5287,127.0205],잠실:[37.518,127.0805]};
const NEAR_KM=1;
const text=v=>String(v??'').replace(/<[^>]+>/g,' ').replace(/\s+/g,' ').trim();
const day=v=>/^\d{4}-\d{2}-\d{2}/.exec(text(v))?.[0]??null;
function km(a,b){const r=Math.PI/180,x=(b[1]-a[1])*r*Math.cos((a[0]+b[0])/2*r),y=(b[0]-a[0])*r;return 6371*Math.hypot(x,y);}
function link(v){try{const u=new URL(text(v));return /^https?:$/.test(u.protocol)?u.href:'';}catch{return '';}}
function regionsOf(row){
 const place=text(row.PLACE);
 const named=Object.keys(PARKS).filter(r=>place.includes(r)&&/한강|선착장|물빛|서울함|자벌레|세빛섬/.test(place));
 if(named.length)return named;
 // 자료에 따라 위도와 경도가 바뀌어 들어와 값의 범위로 구분
 const [a,b]=[Number(row.LAT),Number(row.LOT)];
 const at=a>36&&a<39?[a,b]:[b,a];
 if(!(at[0]>36&&at[0]<39&&at[1]>126&&at[1]<128)||!place.includes('한강'))return [];
 const [name,distance]=Object.entries(PARKS).map(([n,p])=>[n,km(at,p)]).sort((x,y)=>x[1]-y[1])[0];
 return distance<=NEAR_KM?[name]:[];
}
function parseEvents(rows,today){
 const seen=new Set();
 return (Array.isArray(rows)?rows:[]).flatMap(row=>{
  const title=text(row.TITLE),start=day(row.STRTDATE),end=day(row.END_DATE),regions=regionsOf(row);
  if(!title||!start||!end||end<today||!regions.length||seen.has(title+start))return [];
  seen.add(title+start);
  return [{title,regions,place:text(row.PLACE),start,end,time:text(row.PRO_TIME),fee:text(row.USE_FEE)||text(row.IS_FREE),url:link(row.HMPG_ADDR)||link(row.ORG_LINK)}];
 }).sort((x,y)=>x.start.localeCompare(y.start));
}
async function page(key,from,to){
 const r=await fetch(`http://openapi.seoul.go.kr:8088/${encodeURIComponent(key)}/json/culturalEventInfo/${from}/${to}/`,{signal:AbortSignal.timeout(9000)});
 if(!r.ok)throw new Error('HTTP '+r.status);
 const body=(await r.json()).culturalEventInfo;
 if(!body?.row)throw new Error('no rows');
 return body.row;
}
module.exports=async(req,res)=>{
 if(req.method!=='GET')return res.status(405).json({error:'Method not allowed'});
 const key=process.env.SEOUL_PARKING_API_KEY;
 if(!key)return res.status(200).json({status:'not-configured',events:[]});
 try{
  const today=new Date(Date.now()+9*36e5).toISOString().slice(0,10);
  const rows=(await Promise.all([page(key,1,1000),page(key,1001,2000)])).flat();
  res.setHeader('Cache-Control','public, s-maxage=21600, stale-while-revalidate=86400');
  return res.status(200).json({status:'ok',source:'서울 열린데이터광장 문화행사 정보',events:parseEvents(rows,today)});
 }catch{return res.status(200).json({status:'unavailable',events:[]});}
};
module.exports.parseEvents=parseEvents;
