import 'package:flutter_test/flutter_test.dart';
import 'package:nanji_flutter/prediction.dart';
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('original-data model yields bounded hourly forecasts',()async{
  final model=await NanjiModel.load();
  expect(model,isNotNull);
  final points=model!.forecast(DateTime(2026,12,21,10),620,250);
  expect(points.length,12);
  expect(points.first.time.hour,11);
  expect(points.every((p)=>p.free>=0&&p.free<=p.capacity),isTrue);
  expect(model.forecast(DateTime(2026),10,20),isEmpty);
 });
}
