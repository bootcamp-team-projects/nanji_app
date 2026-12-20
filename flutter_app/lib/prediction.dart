import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart';

class ForecastPoint {
 final DateTime time; final int free; final int capacity;
 const ForecastPoint(this.time,this.free,this.capacity);
 double get rate=>1-free/capacity;
 String get clock=>'${time.hour.toString().padLeft(2,'0')}:00';
 String get status=>rate>=.9?'매우 혼잡':rate>=.7?'혼잡':rate>=.4?'보통':'여유';
}
class NanjiModel {
 final Map<String,dynamic> j;
 NanjiModel(this.j);
 static Future<NanjiModel?> load() async {
  try{final data=jsonDecode(await rootBundle.loadString('assets/model.json')) as Map<String,dynamic>;return data['available']==true?NanjiModel(data):null;}catch(_){return null;}
 }
 double _v(String key,String index,double fallback)=>((j[key] as Map?)?[index] as num?)?.toDouble()??fallback;
 double delta(DateTime t){
  final h=t.hour,m=t.month,off=t.weekday>=6?1:0;
  final mw=_v('monthWeight','$m',1),hw=_v('hourWeight','$h',1);
  final exact=t.toIso8601String().split('.').first;
  final w=_v('windExact',exact,_v('windMonthDayHour','$m-${t.day}-$h',_v('windHour','$h',(j['windMedian'] as num).toDouble())));
  final x=[_v('base','$off-$h',0)*mw*hw,mw,hw,off.toDouble(),math.sin(2*math.pi*h/24),math.cos(2*math.pi*h/24),math.sin(2*math.pi*m/12),math.cos(2*math.pi*m/12),0.0,w];
  double y=(j['intercept'] as num).toDouble();
  for(var i=0;i<x.length;i++){y+=((x[i]-(j['means'][i] as num).toDouble())/(j['scales'][i] as num).toDouble())*(j['coef'][i] as num).toDouble();}
  return y;
 }
 List<ForecastPoint> forecast(DateTime now,int capacity,int occupied,{int hours=12}){
  if(capacity<=0||occupied<0||occupied>capacity)return [];
  var count=occupied;final current=DateTime(now.year,now.month,now.day,now.hour);
  return List.generate(hours,(i){final t=current.add(Duration(hours:i+1));count=(count+delta(t)).round().clamp(0,capacity).toInt();return ForecastPoint(t,capacity-count,capacity);});
 }
}
