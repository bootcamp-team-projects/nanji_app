const {test}=require('node:test');
const assert=require('node:assert/strict');
const {parseEvents}=require('../api/events.js');
const base={TITLE:'강변 음악회',PLACE:'여의도한강공원 물빛무대',STRTDATE:'2026-12-20 00:00:00.0',END_DATE:'2026-12-30 00:00:00.0',USE_FEE:'',IS_FREE:'무료',HMPG_ADDR:'https://example.kr/a',LAT:'37.53',LOT:'126.93'};
const run=(...rows)=>parseEvents(rows,'2026-12-26');
test('한강공원 행사를 공원과 연결한다',()=>{
 const [e]=run(base);
 assert.deepEqual([e.regions,e.start,e.end,e.fee],[['여의도'],'2026-12-20','2026-12-30','무료']);
});
test('끝난 행사, 중복, 한강 밖 행사는 뺀다',()=>{
 assert.equal(run({...base,END_DATE:'2026-12-25'}).length,0);
 assert.equal(run(base,{...base}).length,1);
 assert.equal(run({...base,PLACE:'잠실 롯데콘서트홀'}).length,0);
});
test('위도·경도가 바뀌어도 가까운 공원을 찾는다',()=>{
 assert.deepEqual(run({...base,PLACE:'한강 특설무대',LAT:'126.8725',LOT:'37.5684'})[0].regions,['난지']);
 assert.equal(run({...base,PLACE:'한강 특설무대',LAT:'37.60',LOT:'127.05'}).length,0);
});
test('안전하지 않은 링크와 잘못된 입력을 거른다',()=>{
 assert.equal(run({...base,HMPG_ADDR:'javascript:alert(1)'})[0].url,'');
 assert.deepEqual(parseEvents(null,'2026-12-26'),[]);
});
