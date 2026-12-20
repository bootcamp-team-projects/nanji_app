import 'package:flutter_test/flutter_test.dart';
import 'package:nanji_flutter/main.dart';
void main(){
 test('capacity and occupied values yield free spaces',(){expect(examples.first.free,108);expect(examples.first.status,'여유');});
 test('missing and invalid data do not become zero availability',(){
  const lot=Lot('id','test','',10,20,null,null,null,null,'');
  expect(lot.free,isNull);expect(lot.status,'정보 없음');
 });
 test('JSON numeric mapping',(){final lot=Lot.fromJson({'id':'1','name':'test','capacity':10,'occupied':8,'lat':37.5,'lng':127});expect(lot.free,2);expect(lot.point!.longitude,127);});
}
