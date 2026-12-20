const PARK = /한강|난지한강|망원한강|여의도한강|반포한강|뚝섬한강|잠원한강|잠실한강|광나루한강|이촌한강|양화한강|강서한강/;
const number = (v) => v === null || v === undefined || String(v).trim()==='' || !Number.isFinite(Number(v)) ? null : Number(v);
const integer = (v) => { const n=number(v); return n!==null && Number.isInteger(n) && n>=0?n:null; };
function normalize(row) {
 const name=String(row.PKLT_NM??row.PARKING_NAME??'');
 if (!PARK.test(name)) return null;
 const id=String(row.PKLT_CD??row.PARKING_CODE??'');
 if (!id) return null;
 const capacity=integer(row.TPKCT??row.CAPACITY);
 const candidate=integer(row.NOW_PRK_VHCL_CNT);
 const hasRealtime=String(row.PRK_STTS_YN??'').trim()==='Y' || String(row.PRK_STTS_YN??'')==='1';
 const updated=String(row.NOW_PRK_VHCL_UPDT_TM??'');
 const occupied=hasRealtime && updated && capacity!==null && candidate!==null && candidate<=capacity ? candidate:null;
 const x=number(row.LAT), y=number(row.LOT??row.LNG);
 const coordinates=x!==null&&y!==null&&x>=37&&x<=38&&y>=126&&y<=128;
 return {id,name,address:String(row.ADDR??''),capacity,occupied,fee:integer(row.BSC_PRK_CRG??row.RATES),minutes:integer(row.BSC_PRK_HR??row.TIME_RATE),lat:coordinates?x:null,lng:coordinates?y:null,updated};
}
module.exports=async (req,res)=>{
 if(req.method!=='GET')return res.status(405).json({error:'Method not allowed'});
 const key=process.env.SEOUL_PARKING_API_KEY;
 if(!key)return res.status(503).json({error:'Parking feed is not configured'});
 try{
  const base='https://openapi.seoul.go.kr:8088';
  const response=await fetch(base+'/'+encodeURIComponent(key)+'/json/GetParkingInfo/1/1000/',{signal:AbortSignal.timeout(12000),redirect:'error'});
  if(!response.ok)throw Error('Upstream unavailable');
  const data=await response.json();
  const rows=data.GetParkingInfo?.row;
  if(!Array.isArray(rows))throw Error('Unexpected response');
  const lots=[...new Map(rows.map(normalize).filter(Boolean).map(l=>[l.id,l])).values()];
  if(!lots.length)return res.status(503).json({error:'No Hangang parking records in source'});
  res.setHeader('Cache-Control','public, s-maxage=300, stale-while-revalidate=60');
  return res.status(200).json({source:'서울특별시 공공데이터',lots});
 }catch{return res.status(503).json({error:'Parking feed temporarily unavailable'});}
};
module.exports.normalize=normalize;
