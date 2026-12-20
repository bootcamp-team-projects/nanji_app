import 'dart:convert';
import 'prediction.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const navy = Color(0xff142c36);
const teal = Color(0xff247bc3);
const paper = Color(0xfff1f6fb);
const muted = Color(0xff60736e);
const center = LatLng(37.528, 126.94);
const parks = ['전체', '난지', '망원', '여의도', '반포', '뚝섬', '잠원', '잠실', '광나루', '이촌', '양화', '강서'];
void main() => runApp(const ParkingApp());

class Lot {
  final String id, name, address, updated, source;
  final int? capacity, occupied, fee, minutes;
  final double? lat, lng;
  const Lot(this.id,this.name,this.address,this.capacity,this.occupied,this.fee,this.minutes,this.lat,this.lng,this.updated,[this.source='']);
  factory Lot.fromJson(Map<String,dynamic> j) => Lot(
    j['id'].toString(), j['name'].toString(), j['address']?.toString() ?? '',
    j['capacity'] as int?, j['occupied'] as int?,j['fee'] as int?,j['minutes'] as int?,
    (j['lat'] as num?)?.toDouble(),(j['lng'] as num?)?.toDouble(),j['updated']?.toString() ?? '',j['source']?.toString() ?? '');
  int? get free => capacity != null && occupied != null && capacity! > 0 && occupied! >= 0 && occupied! <= capacity! ? capacity!-occupied! : null;
  double? get ratio => free==null ? null : occupied!/capacity!;
  String get status => ratio==null ? '정보 없음' : ratio! >= .9 ? '만차 임박' : ratio! >= .65 ? '혼잡' : '여유';
  Color get color => ratio==null ? muted : ratio! >= .9 ? const Color(0xffc9404c) : ratio! >= .65 ? const Color(0xffa96012) : teal;
  LatLng? get point => lat==null||lng==null ? null : LatLng(lat!,lng!);
}
const examples = [
 Lot('demo-n','난지 한강공원 예시','마포구 한강공원 인근',160,52,1000,30,37.565,126.872,'예시'),
 Lot('demo-m','망원 한강공원 예시','마포구 한강공원 인근',120,83,1000,30,37.55,126.894,'예시'),
 Lot('demo-y','여의도 한강공원 예시','영등포구 한강공원 인근',200,112,1000,30,37.527,126.934,'예시'),
 Lot('demo-b','반포 한강공원 예시','서초구 한강공원 인근',130,121,1000,30,37.51,126.997,'예시'),
 Lot('demo-t','뚝섬 한강공원 예시','광진구 한강공원 인근',180,75,1000,30,37.529,127.069,'예시'),
];
class ParkingApp extends StatelessWidget {
 const ParkingApp({super.key});
 @override Widget build(BuildContext context) => MaterialApp(
   debugShowCheckedModeBanner:false,title:'자리난지',theme:ThemeData(
   useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:teal,surface:paper),
   scaffoldBackgroundColor:paper, fontFamily: null,
   inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(18),borderSide:BorderSide.none)),
   cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20))),
 ),home:const Home());
}
class Home extends StatefulWidget {
 const Home({super.key});
 @override State<Home> createState()=>_HomeState();
}
class _HomeState extends State<Home> {
 List<Lot> lots=examples;
 Set<String> saved={}, watched={};
 NanjiModel? model; bool analysis=false, stale=false; int lead=30; String sourceName='';
 final List<String> alerts=[];
 bool demo=true,loading=false,onlyFree=false,showMap=true;
 int tab=2;
 String park='전체',query='',sort='빈자리 많은 순',notice='서울시 API 연결 확인 중';
 DateTime? fetchedAt;
 final search=TextEditingController();
 final map=MapController();
 static const endpoint=String.fromEnvironment('PARKING_API_URL');
 @override void initState(){super.initState();restore();refresh();NanjiModel.load().then((m){if(mounted)setState(()=>model=m);});}
 @override void dispose(){search.dispose();map.dispose();super.dispose();}
 Future<void> restore() async {
  final p=await SharedPreferences.getInstance();
  if(mounted)setState((){saved=(p.getStringList('nanji.saved.v1')??[]).toSet();watched=(p.getStringList('nanji.watched.v1')??[]).toSet();});
 }
 Future<void> toggle(Lot l) async {
  setState(()=>saved.contains(l.id)?saved.remove(l.id):saved.add(l.id));
  final p=await SharedPreferences.getInstance();await p.setStringList('nanji.saved.v1',saved.toList());
 }
 Future<void> refresh() async {
  if(loading)return;
  setState(()=>loading=true);
  try{
   final uri=endpoint.isNotEmpty? Uri.parse(endpoint) : kIsWeb?Uri.base.resolve('/api/parking'):null;
   if(uri==null)throw Exception('API not configured');
   final response=await http.get(uri).timeout(const Duration(seconds:25));
   if(response.statusCode!=200)throw Exception('API unavailable');
   final body=jsonDecode(response.body) as Map<String,dynamic>;
   final data=(body['lots'] as List).map((e)=>Lot.fromJson(Map<String,dynamic>.from(e as Map))).toList();
   if(data.isEmpty)throw Exception('No Hangang rows');
   if(mounted)setState((){for(final l in data){final old=lots.where((x)=>x.id==l.id).firstOrNull;if(watched.contains(l.id)&&old?.free!=null&&l.free!=null&&old!.free!<=0&&l.free!>0)alerts.insert(0,'${l.name} 빈자리가 생겼습니다.');}lots=data;demo=false;stale=false;fetchedAt=DateTime.now();sourceName=body['source']?.toString()??'공공데이터';notice='공공데이터 · 공원별 합계 및 개별 조회';});
  }catch(_){
   if(mounted)setState((){if(demo){lots=examples;notice='예시 데이터 · 실시간 연결 미확인';}else{stale=true;notice='갱신 실패 · 이전 조회 정보';}});
  }finally{if(mounted)setState(()=>loading=false);}
 }
 List<Lot> get filtered {
  final q=query.trim().toLowerCase();
  final items=lots.where((l)=>(tab!=3||saved.contains(l.id))&&(park=='전체'||l.name.contains(park))&&(!onlyFree||(l.free??0)>0)&&(q.isEmpty||'${l.name} ${l.address}'.toLowerCase().contains(q))).toList();
  items.sort((a,b){
   if(sort=='이름순')return a.name.compareTo(b.name);
   if(sort=='난지 기준 가까운 순'){
    final d=Distance();
    return (a.point==null?double.infinity:d.as(LengthUnit.Kilometer,const LatLng(37.565,126.872),a.point!)).compareTo(b.point==null?double.infinity:d.as(LengthUnit.Kilometer,const LatLng(37.565,126.872),b.point!));
   }return (b.free??-1).compareTo(a.free??-1);
  });return items;
 }
 void detail(Lot l)=>showModalBottomSheet(context:context,isScrollControlled:true,showDragHandle:true,builder:(context)=>SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(24,0,24,24),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
  Text(l.name,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w800,color:navy)),const SizedBox(height:8),Text(l.address,style:const TextStyle(color:muted)),const SizedBox(height:20),
  Row(children:[Expanded(child:metric('빈자리',l.free?.toString()??'—',l.color)),const SizedBox(width:10),Expanded(child:metric('전체 면수',l.capacity?.toString()??'—',navy))]),
  const SizedBox(height:16),Text('기본 요금  ${l.fee==null?'정보 없음':'${l.fee}원 / ${l.minutes??"?"}분'}'),const SizedBox(height:8),Text('데이터 시각  ${l.updated.isEmpty?'미제공':l.updated}'),const SizedBox(height:8),
  Text(l.id.startsWith('demo')?'시연용 예시이며 실제 주차 정보가 아닙니다.':'조회 출처: ${l.source.isEmpty?sourceName:l.source} · 현장 상황과 다를 수 있습니다.',style:const TextStyle(color:muted)),
  const SizedBox(height:20),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:l.id.startsWith('demo')?null:()async{final uri=Uri.https('www.google.com','/maps/dir/',{'api':'1','destination':l.point==null?l.name:'${l.lat},${l.lng}'});if(!await launchUrl(uri,mode:LaunchMode.externalApplication)&&context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('지도 앱을 열 수 없습니다.')));},icon:const Icon(Icons.directions),label:const Text('지도에서 길찾기'))),
 ]))));
 Widget metric(String title,String value,Color color)=>Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:paper,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:muted,fontSize:12)),const SizedBox(height:6),Text(value,style:TextStyle(fontSize:27,fontWeight:FontWeight.w800,color:color))]));
 Widget tile(Lot l)=>Card(margin:const EdgeInsets.only(bottom:10),child:InkWell(borderRadius:BorderRadius.circular(20),onTap:()=>detail(l),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:42,height:42,decoration:BoxDecoration(color:l.color.withAlpha(20),borderRadius:BorderRadius.circular(13)),child:Icon(Icons.local_parking,color:l.color)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(l.name,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16,color:navy)),const SizedBox(height:4),Text(l.id.startsWith('portal-')?'${l.address} · 지구별 집계':l.address,style:const TextStyle(color:muted,fontSize:12))])),IconButton(tooltip:'빈자리 알림 설정',onPressed:()=>watch(l),icon:Icon(watched.contains(l.id)?Icons.notifications_active:Icons.notifications_none,color:teal)),IconButton(tooltip:'즐겨찾기',onPressed:()=>toggle(l),icon:Icon(saved.contains(l.id)?Icons.favorite:Icons.favorite_border,color:saved.contains(l.id)?teal:muted))]),
  const SizedBox(height:12),Row(children:[Text(l.free==null?'빈자리 미제공':'${l.free}면 남음',style:TextStyle(color:l.color,fontWeight:FontWeight.w800,fontSize:20)),const Spacer(),Text(l.status,style:TextStyle(color:l.color,fontWeight:FontWeight.w700))]),const SizedBox(height:9),
  if(l.ratio!=null)ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:l.ratio,color:l.color,backgroundColor:paper,minHeight:7)),
  const SizedBox(height:8),Text('전체 ${l.capacity??"—"}면 · ${l.fee==null?"요금 미제공":"${l.fee}원 / ${l.minutes??"?"}분"}',style:const TextStyle(color:muted,fontSize:12)),
 ]))));
 Widget mapView(List<Lot> data)=>ClipRRect(borderRadius:BorderRadius.circular(20),child:SizedBox(height:285,child:Stack(children:[
  FlutterMap(mapController:map,options:const MapOptions(initialCenter:center,initialZoom:11),children:[
   TileLayer(urlTemplate:'https://tile.openstreetmap.org/{z}/{x}/{y}.png',userAgentPackageName:'org.bootcamp.nanji_flutter'),
   MarkerLayer(markers:data.where((l)=>l.point!=null).map((l)=>Marker(point:l.point!,width:72,height:44,child:GestureDetector(onTap:()=>detail(l),child:Container(alignment:Alignment.center,decoration:BoxDecoration(color:l.color,borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white,width:2)),child:Text(l.free==null?'P':'P ${l.free}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)))))).toList()),
  ]),
  Positioned(bottom:5,right:5,child:Material(color:Colors.white,child:InkWell(onTap:()=>launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),child:const Padding(padding:EdgeInsets.all(4),child:Text('© OpenStreetMap contributors',style:TextStyle(fontSize:10)))))),
  Positioned(top:10,left:10,child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:7),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(10)),child:Text(demo?'예시 위치':'좌표 제공 주차장',style:const TextStyle(fontWeight:FontWeight.w600)))),
 ])));
 Future<void> watch(Lot l) async {
  setState(()=>watched.contains(l.id)?watched.remove(l.id):watched.add(l.id));
  final p=await SharedPreferences.getInstance();await p.setStringList('nanji.watched.v1',watched.toList());
 }
 Lot? get nanji=>lots.where((l)=>l.id=='portal-난지'||l.id=='demo-n').firstOrNull;
 List<ForecastPoint> get forecasts {
  final l=nanji; if(l==null||l.free==null||model==null||stale)return [];
  if(!demo && !l.id.startsWith('portal-') && !l.name.contains('전체'))return [];
  final now=DateTime.now().toUtc().add(const Duration(hours:9));
  return model!.forecast(now,l.capacity!,l.occupied!,hours:12);
 }
 void navigate(int i,{bool hourly=false})=>setState((){tab=i;analysis=hourly;query='';search.clear();park='전체';onlyFree=false;});
 Widget title(String s)=>Text(s,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w800,color:navy));
 Widget action(String name,String description,IconData icon,VoidCallback onTap)=>Card(child:ListTile(leading:CircleAvatar(backgroundColor:const Color(0xffe5f3ff),child:Icon(icon,color:teal)),title:Text(name,style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(description),trailing:const Icon(Icons.chevron_right),onTap:onTap));
 Widget header(){
  final l=nanji;final f=forecasts;final best=f.isEmpty?null:f.reduce((a,b)=>a.free>=b.free?a:b);final worst=f.isEmpty?null:f.reduce((a,b)=>a.free<=b.free?a:b);
  return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Container(width:double.infinity,padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xffb4e5ff),Color(0xff76b6f3)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(25)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('난지한강공원 · 현재 주차 현황',style:TextStyle(color:navy,fontWeight:FontWeight.w700)),const SizedBox(height:15),
    Row(crossAxisAlignment:CrossAxisAlignment.end,children:[Text(l?.free?.toString()??'—',style:const TextStyle(fontSize:56,fontWeight:FontWeight.w900,height:1,color:navy)),const SizedBox(width:8),Padding(padding:const EdgeInsets.only(bottom:6),child:Text('/ ${l?.capacity??"—"}대',style:const TextStyle(fontSize:18,color:navy))),const Spacer(),if(l!=null)Chip(label:Text(l.status))]),
    const SizedBox(height:8),const Text('현재 남은 자리',style:TextStyle(color:navy)),
    const SizedBox(height:15),if(l?.ratio!=null)ClipRRect(borderRadius:BorderRadius.circular(10),child:LinearProgressIndicator(value:l!.ratio,minHeight:10,color:teal,backgroundColor:Colors.white70)),
   ])),
   const SizedBox(height:20),title('미래 예측'),const SizedBox(height:10),
   Row(children:[Expanded(child:metric('1시간 후 예상 자리',f.isEmpty?'—':'${f.first.free}대',teal)),const SizedBox(width:8),Expanded(child:metric('2시간 후 예상 자리',f.length<2?'—':'${f[1].free}대',teal))]),
   const SizedBox(height:8),Card(child:ListTile(leading:const Icon(Icons.warning_amber_rounded,color:Color(0xffb06b17)),title:const Text('가장 혼잡할 것으로 예상되는 시간'),subtitle:Text(worst==null?'예측 데이터 준비 중':worst.clock))),
   Card(child:ListTile(leading:const Icon(Icons.check_circle_outline,color:teal),title:const Text('추천 방문 시간'),subtitle:Text(best==null?'예측 데이터 준비 중':best.clock))),
   if(demo)const Text('예측 화면은 예시 기준으로 표시됩니다. 실제 출발에 사용하지 마세요.',style:TextStyle(color:muted,fontSize:12)),
   const SizedBox(height:10),action('대체 주차장 보기','지도에서 주변 주차장 확인',Icons.map_outlined,()=>navigate(0)),
   action('출발 타이밍 추천','예상 도착 시각별 주차 가능 면수',Icons.schedule,()=>navigate(1)),
   action('시간대별 분석','기존 Ridge 모델 기반 예측 그래프',Icons.show_chart,()=>navigate(1,hourly:true)),
  ]);
 }
 Widget timing(){
  final f=forecasts;final best=f.isEmpty?null:f.reduce((a,b)=>a.free>=b.free?a:b);final worst=f.isEmpty?null:f.reduce((a,b)=>a.free<=b.free?a:b);
  return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   title(analysis?'시간대별 혼잡도 분석':'출발 타이밍 추천'),const SizedBox(height:8),Text(demo?'예시 현재 면수 기반 예측 · 실제 출발에 사용하지 마세요.':'난지 메인 주차장 기준 · 과거 기상 패턴 활용 예측',style:const TextStyle(color:muted)),
   const SizedBox(height:12),SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('출발 추천')),ButtonSegment(value:true,label:Text('시간대 분석'))],selected:{analysis},onSelectionChanged:(s)=>setState(()=>analysis=s.first)),
   const SizedBox(height:16),
   if(f.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(20),child:Text('현재 주차 면수 또는 학습 모델이 준비되지 않아 예측값을 표시할 수 없습니다.'))),
   if(f.isNotEmpty)...[
    Row(children:[Expanded(child:metric('여유 예상',best!.clock,teal)),const SizedBox(width:10),Expanded(child:metric('혼잡 예상',worst!.clock,const Color(0xffb06b17)))]),
    const SizedBox(height:12),
    if(analysis)Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     const Text('시간별 예상 혼잡도',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),const SizedBox(height:16),
     ...f.map((p)=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[SizedBox(width:48,child:Text(p.clock)),Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(7),child:LinearProgressIndicator(value:p.rate,minHeight:12,color:p.rate>.7?const Color(0xffdc9155):teal,backgroundColor:paper))),const SizedBox(width:12),SizedBox(width:44,child:Text('${(p.rate*100).round()}%'))]))),
     const SizedBox(height:10),const Text('파란색: 예상 여유·보통 / 주황색: 예상 혼잡',style:TextStyle(color:muted,fontSize:12)),
    ])))else ...[
     Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('예상 이동 시간',style:TextStyle(fontWeight:FontWeight.bold)),DropdownButton<int>(value:lead,items:[15,30,45,60,90].map((i)=>DropdownMenuItem(value:i,child:Text('$i분'))).toList(),onChanged:(v){if(v!=null)setState(()=>lead=v);})]))),
     ...f.take(6).map((p){final d=p.time.subtract(Duration(minutes:lead));return Card(child:ListTile(leading:const Icon(Icons.schedule,color:teal),title:Text('출발 ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')} → 도착 ${p.clock}'),subtitle:Text('예상 ${p.free}면 · ${p.status}'),trailing:Text('${p.free}면',style:const TextStyle(fontWeight:FontWeight.bold))));}),
    ],
   ],
   const SizedBox(height:12),const Text('AI 모델: 기존 2022–2025 시간대별 데이터와 Ridge(alpha=100) 구조를 이식했습니다. 미래 실측 기상은 제공되지 않아 과거 풍속 패턴을 사용하며, 예측값은 실제와 다를 수 있습니다.',style:TextStyle(color:muted,fontSize:12)),
  ]);
 }
 void showAlerts()=>showDialog(context:context,builder:(c)=>AlertDialog(title:const Text('알림함'),content:Text(alerts.isEmpty?'새로고침 시 감시 중인 주차장이 만차에서 빈자리로 바뀌면 이곳에 안내됩니다.':alerts.join('\n')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('확인'))]));
 void info(String title,String body)=>showDialog(context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(body),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('확인'))]));
 Widget profile()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  title('마이페이지'),const SizedBox(height:12),
  Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person_outline)),title:const Text('게스트 사용자'),subtitle:const Text('현재 기기에 즐겨찾기와 알림 설정을 저장합니다.'))),
  Row(children:[Expanded(child:metric('즐겨찾기','${saved.length}',teal)),const SizedBox(width:8),Expanded(child:metric('알림 설정','${watched.length}',teal))]),
  const SizedBox(height:12),action('알림함','새로고침 시 감지된 빈자리 알림',Icons.notifications_none,showAlerts),
  action('시간대별 분석','예측 데이터를 확인하세요',Icons.bar_chart,()=>navigate(1,hourly:true)),
  action('로그인','Google · 카카오 · 네이버 · Apple',Icons.login,()=>info('소셜 로그인','원본 팀 서비스와 분리된 Flutter 버전입니다. 소셜 로그인 제공자 및 독립 인증 서버 설정이 완료되면 사용할 수 있습니다.')),
  action('앱 정보','자리난지 Flutter 1.1.0',Icons.info_outline,()=>info('앱 정보','한강공원 주차현황 및 출발 타이밍 안내. 공공데이터는 현장과 다를 수 있습니다.')),
  action('개인정보 및 저장 정보','기기 내 저장 설정 관리',Icons.privacy_tip_outlined,()=>info('개인정보','현재 게스트 모드에서 계정이나 위치는 서버에 저장하지 않습니다. 즐겨찾기 및 알림은 기기 내에 저장됩니다.')),
  action('이용 안내','서울특별시 공공데이터',Icons.description_outlined,()=>launchUrl(Uri.parse('https://www.ihangangpark.kr/parking/region/region12'))),
 ]);
 @override Widget build(BuildContext context){
  const nearby=[
   Lot('near-camp','난지 캠핑장 주차장','마포구 상암동 난지한강공원 일대',null,null,null,null,37.5700,126.8795,''),
   Lot('near-sky','하늘공원 주차장','마포구 하늘공원로 일대',null,null,null,null,37.5697,126.8780,''),
   Lot('near-world','월드컵공원 주차장','마포구 월드컵로 일대',null,null,null,null,37.5710,126.8810,''),
  ];
  final data=[...filtered,if(tab==3)...nearby.where((l)=>saved.contains(l.id)&&(!onlyFree)&&(query.isEmpty||l.name.contains(query))&&(park=='전체'||l.name.contains(park)))];
  return Scaffold(appBar:AppBar(backgroundColor:paper,title:const Row(children:[Icon(Icons.local_parking,color:teal),SizedBox(width:7),Text('자리난지',style:TextStyle(color:navy,fontWeight:FontWeight.w900))]),actions:[IconButton(tooltip:'알림함',onPressed:showAlerts,icon:const Icon(Icons.notifications_none)),IconButton(tooltip:'새로고침',onPressed:loading?null:refresh,icon:loading?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.refresh)),const SizedBox(width:10)]),
  bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>navigate(i),destinations:const [
 NavigationDestination(icon:Icon(Icons.map_outlined),selectedIcon:Icon(Icons.map),label:'대체주차장'),
 NavigationDestination(icon:Icon(Icons.schedule),label:'출발타이밍'),
 NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'홈'),
 NavigationDestination(icon:Icon(Icons.star_border),selectedIcon:Icon(Icons.star),label:'즐겨찾기'),
 NavigationDestination(icon:Icon(Icons.person_outline),selectedIcon:Icon(Icons.person),label:'마이페이지'),
 ]),body:SafeArea(child:RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
   Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:900),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:demo?const Color(0xffffefcf):const Color(0xffe0f3e9),borderRadius:BorderRadius.circular(12)),child:Row(children:[Icon(demo?Icons.science_outlined:Icons.cloud_done_outlined,size:18,color:navy),const SizedBox(width:8),Expanded(child:Text(notice,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:12,color:navy))),if(fetchedAt!=null)Text('${fetchedAt!.hour.toString().padLeft(2,'0')}:${fetchedAt!.minute.toString().padLeft(2,'0')}',style:const TextStyle(fontSize:12))])),
    const SizedBox(height:16),
    if(tab==2)header()else if(tab==1)timing()else if(tab==4)profile()else ...[
     title(tab==3?'즐겨찾기':'대체 주차장'),
     const SizedBox(height:10),
     TextField(controller:search,onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:'공원 또는 주차장 검색',suffixIcon:query.isEmpty?null:IconButton(onPressed:()=>setState((){query='';search.clear();}),icon:const Icon(Icons.close)))),
     const SizedBox(height:10),
     SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:parks.map((p)=>Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(label:Text(p),selected:park==p,onSelected:(_)=>setState(()=>park=p)))).toList())),
     const SizedBox(height:12),
     if(tab==0)mapView([...data,...nearby]),
     if(tab==0)const SizedBox(height:14),
     Row(children:[FilterChip(label:const Text('빈자리만'),selected:onlyFree,onSelected:(v)=>setState(()=>onlyFree=v)),const Spacer(),DropdownButton<String>(value:sort,underline:const SizedBox(),items:['빈자리 많은 순','난지 기준 가까운 순','이름순'].map((s)=>DropdownMenuItem(value:s,child:Text(s,style:const TextStyle(fontSize:13)))).toList(),onChanged:(s){if(s!=null)setState(()=>sort=s);})]),
     const SizedBox(height:8),
     Text('${data.length}개 주차장',style:const TextStyle(fontWeight:FontWeight.w700,color:muted)),const SizedBox(height:8),
     if(data.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(24),child:Center(child:Text('조건에 맞는 주차장이 없습니다.')))),
     ...data.map(tile),
     if(tab==0 && !onlyFree && park=='전체' && query.isEmpty)...[const SizedBox(height:12),title('난지 인근 대체 주차장'),const Text('기존 앱의 지도 위치 · 실시간 면수는 미제공',style:TextStyle(color:muted)),...nearby.map(tile)],
    ],
    const SizedBox(height:18),const Text('서울특별시 공공데이터 · 실제 현장 안내를 우선 확인하세요.',style:TextStyle(fontSize:11,color:muted)),
   ]))),
  ]))));
 }
}
