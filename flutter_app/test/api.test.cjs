const {test}=require('node:test');
const assert=require('node:assert/strict');
const api=require('../api/parking.js');
const names=['강서','난지','망원','이촌','뚝섬','광나루','양화','여의도','반포','잠원','잠실'];
const row=(tag,first,cells)=>`<tr>${[first,...cells].map(c=>`<${tag}>${c}</${tag}>`).join('')}</tr>`;
// 2026-12-26 11:09 공식 포털에서 확인한 값
const html=`<p>정보제공시간 <em>11:09:07 AM KST</em></p><table>${row('th','주차장',[...names,'전체'])}${row('td','총주차면',['99','620','332','445','674','389','459','1,776','669','722','387','6,572'])}${row('td','주차<br>가능대수',['93','637','254','261','457','289','367','2,247','725','528','535','6,393'])}</table>`;
test('공원 11곳의 면수, 원본 집계값, 위치를 전달한다',()=>{
 const lots=api.parsePortal(html);
 assert.equal(lots.length,11);
 const by=Object.fromEntries(lots.map(l=>[l.region,l]));
 assert.deepEqual([by['망원'].capacity,by['망원'].reported,by['망원'].occupied],[332,254,78]);
 assert.deepEqual([by['난지'].reported,by['난지'].occupied],[637,null]);
 assert.equal(by['여의도'].reported,2247);
 assert.ok(lots.every(l=>l.lat>37&&l.lng>126&&l.updated.includes('11:09:07')));
});
test('난지 상세 값도 원본 집계를 숨기지 않는다',()=>{
 const l=api.parseNanji('<tr><td>난지1,2,3,4주차장</td><td>서울 마포구 상암동 487-370</td><td>길찾기</td><td>637</td><td>620</td><td>16,764</td></tr>');
 assert.deepEqual([l.capacity,l.reported,l.occupied],[620,637,null]);
});
test('표가 없으면 빈 목록',()=>assert.deepEqual(api.parsePortal('<p>점검 중</p>'),[]));
