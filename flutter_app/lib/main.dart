import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const navy = Color(0xff142c36);
const teal = Color(0xff087f72);
const paper = Color(0xfff4f7f5);
const muted = Color(0xff60736e);
const center = LatLng(37.528, 126.94);
const parks = ['전체', '난지', '망원', '여의도', '반포', '뚝섬', '잠원', '잠실', '광나루', '이촌', '양화', '강서'];
void main() => runApp(const ParkingApp());

class Lot {
  final String id, name, address, updated;
  final int? capacity, occupied, fee, minutes;
  final double? lat, lng;
  const Lot(this.id,this.name,this.address,this.capacity,this.occupied,this.fee,this.minutes,this.lat,this.lng,this.updated);
  factory Lot.fromJson(Map<String,dynamic> j) => Lot(
    j['id'].toString(), j['name'].toString(), j['address']?.toString() ?? '',
    j['capacity'] as int?, j['occupied'] as int?,j['fee'] as int?,j['minutes'] as int?,
    (j['lat'] as num?)?.toDouble(),(j['lng'] as num?)?.toDouble(),j['updated']?.toString() ?? '');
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
   debugShowCheckedModeBanner:false,title:'한강주차',theme:ThemeData(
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
 Set<String> saved={};
 bool demo=true,loading=false,onlyFree=false,showMap=true;
 int tab=0;
 String park='전체',query='',sort='빈자리 많은 순',notice='서울시 API 연결 확인 중';
 DateTime? fetchedAt;
 final search=TextEditingController();
 final map=MapController();
 static const endpoint=String.fromEnvironment('PARKING_API_URL');
 @override void initState(){super.initState();restore();refresh();}
 @override void dispose(){search.dispose();map.dispose();super.dispose();}
 Future<void> restore() async {
  final p=await SharedPreferences.getInstance();
  if(mounted)setState(()=>saved=(p.getStringList('nanji.saved.v1')??[]).toSet());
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
   if(mounted)setState((){lots=data;demo=false;fetchedAt=DateTime.now();notice='서울특별시 공공데이터 · 조회 완료';});
  }catch(_){
   if(mounted)setState((){if(demo){lots=examples;notice='예시 데이터 · 실시간 연결 미확인';}else{notice='갱신 실패 · 이전 조회 정보';}});
  }finally{if(mounted)setState(()=>loading=false);}
 }
 List<Lot> get filtered {
  final q=query.trim().toLowerCase();
  final items=lots.where((l)=>(tab!=2||saved.contains(l.id))&&(park=='전체'||l.name.contains(park))&&(!onlyFree||(l.free??0)>0)&&(q.isEmpty||'${l.name} ${l.address}'.toLowerCase().contains(q))).toList();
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
  Text(demo?'시연용 예시이며 실제 주차 정보가 아닙니다.':'서울특별시 공공데이터 · 현장 상황과 다를 수 있습니다.',style:const TextStyle(color:muted)),
  const SizedBox(height:20),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:demo||l.point==null?null:()async{final uri=Uri.https('www.google.com','/maps/dir/',{'api':'1','destination':'${l.lat},${l.lng}'});if(!await launchUrl(uri,mode:LaunchMode.externalApplication)&&context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('지도 앱을 열 수 없습니다.')));},icon:const Icon(Icons.directions),label:const Text('지도에서 길찾기'))),
 ]))));
 Widget metric(String title,String value,Color color)=>Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:paper,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:muted,fontSize:12)),const SizedBox(height:6),Text(value,style:TextStyle(fontSize:27,fontWeight:FontWeight.w800,color:color))]));
 Widget tile(Lot l)=>Card(margin:const EdgeInsets.only(bottom:10),child:InkWell(borderRadius:BorderRadius.circular(20),onTap:()=>detail(l),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(width:42,height:42,decoration:BoxDecoration(color:l.color.withAlpha(20),borderRadius:BorderRadius.circular(13)),child:Icon(Icons.local_parking,color:l.color)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(l.name,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16,color:navy)),const SizedBox(height:4),Text(l.address,style:const TextStyle(color:muted,fontSize:12))])),IconButton(tooltip:'즐겨찾기',onPressed:()=>toggle(l),icon:Icon(saved.contains(l.id)?Icons.favorite:Icons.favorite_border,color:saved.contains(l.id)?teal:muted))]),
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
  Positioned(top:10,left:10,child:Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:7),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(10)),child:Text(demo?'예시 위치':'주차장 지도',style:const TextStyle(fontWeight:FontWeight.w600)))),
 ])));
 Widget header()=>Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(color:navy,borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  const Text('한강으로 가는 길, 더 가볍게.',style:TextStyle(color:Color(0xffbce9da),fontSize:13,fontWeight:FontWeight.w600)),const SizedBox(height:8),const Text('오늘 어디에\n주차할까요?',style:TextStyle(color:Colors.white,fontSize:30,fontWeight:FontWeight.w800,height:1.2)),
  const SizedBox(height:20),Row(children:[Expanded(child:Text('${lots.where((l)=>(l.free??0)>0).length}곳\n빈자리 확인',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700))),Container(width:1,height:42,color:Colors.white24),const SizedBox(width:16),Expanded(child:Text('${lots.length}곳\n조회 대상',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)))]),
 ]));
 Widget overview()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  const Text('주차 현황',style:TextStyle(fontSize:26,fontWeight:FontWeight.w800,color:navy)),const SizedBox(height:12),
  Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(demo?'예시 혼잡도':'현재 조회 혼잡도',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:18)),const SizedBox(height:14),
   ...lots.map((l)=>Padding(padding:const EdgeInsets.only(bottom:14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(l.name)),Text(l.ratio==null?'미제공':'${(l.ratio!*100).round()}%')]),const SizedBox(height:6),if(l.ratio!=null)LinearProgressIndicator(value:l.ratio,color:l.color,backgroundColor:paper)]))),
   const Text('시간대별 AI 예측은 기존 모델 API의 연동 및 검증 후 제공됩니다. 현재 화면은 조회된 주차 현황만 표시합니다.',style:TextStyle(color:muted,fontSize:13)),
  ]))),
  const SizedBox(height:12),Card(child:ListTile(leading:const Icon(Icons.info_outline),title:const Text('데이터 출처'),subtitle:const Text('서울특별시 공공데이터 · 데이터 미제공, 지연 가능'),onTap:()=>launchUrl(Uri.parse('https://data.seoul.go.kr/dataList/OA-21709/A/1/datasetView.do')))),
 ]);
 @override Widget build(BuildContext context){
  final data=filtered;
  return Scaffold(appBar:AppBar(backgroundColor:paper,title:const Row(children:[Icon(Icons.local_parking,color:teal),SizedBox(width:7),Text('한강주차',style:TextStyle(color:navy,fontWeight:FontWeight.w900))]),actions:[IconButton(tooltip:'새로고침',onPressed:loading?null:refresh,icon:loading?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.refresh)),const SizedBox(width:10)]),
  bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState((){tab=i;query='';search.clear();park='전체';onlyFree=false;}),destinations:const [
   NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'홈'),NavigationDestination(icon:Icon(Icons.map_outlined),selectedIcon:Icon(Icons.map),label:'지도'),NavigationDestination(icon:Icon(Icons.favorite_border),selectedIcon:Icon(Icons.favorite),label:'즐겨찾기'),NavigationDestination(icon:Icon(Icons.bar_chart_outlined),selectedIcon:Icon(Icons.bar_chart),label:'현황'),
  ]),body:SafeArea(child:RefreshIndicator(onRefresh:refresh,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),children:[
   Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:900),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:demo?const Color(0xffffefcf):const Color(0xffe0f3e9),borderRadius:BorderRadius.circular(12)),child:Row(children:[Icon(demo?Icons.science_outlined:Icons.cloud_done_outlined,size:18,color:navy),const SizedBox(width:8),Expanded(child:Text(notice,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:12,color:navy))),if(fetchedAt!=null)Text('${fetchedAt!.hour.toString().padLeft(2,'0')}:${fetchedAt!.minute.toString().padLeft(2,'0')}',style:const TextStyle(fontSize:12))])),
    const SizedBox(height:16),
    if(tab==3)overview()else ...[
     if(tab==0)header(),
     if(tab==0)const SizedBox(height:18),
     if(tab==2)const Text('즐겨찾기',style:TextStyle(fontSize:26,fontWeight:FontWeight.w800,color:navy)),
     TextField(controller:search,onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:'공원 또는 주차장 검색',suffixIcon:query.isEmpty?null:IconButton(onPressed:()=>setState((){query='';search.clear();}),icon:const Icon(Icons.close)))),
     const SizedBox(height:10),
     SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:parks.map((p)=>Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(label:Text(p),selected:park==p,onSelected:(_)=>setState(()=>park=p)))).toList())),
     const SizedBox(height:12),
     if(tab==1)mapView(data),
     if(tab==1)const SizedBox(height:14),
     Row(children:[FilterChip(label:const Text('빈자리만'),selected:onlyFree,onSelected:(v)=>setState(()=>onlyFree=v)),const Spacer(),DropdownButton<String>(value:sort,underline:const SizedBox(),items:['빈자리 많은 순','난지 기준 가까운 순','이름순'].map((s)=>DropdownMenuItem(value:s,child:Text(s,style:const TextStyle(fontSize:13)))).toList(),onChanged:(s){if(s!=null)setState(()=>sort=s);})]),
     const SizedBox(height:8),
     Text('${data.length}개 주차장',style:const TextStyle(fontWeight:FontWeight.w700,color:muted)),const SizedBox(height:8),
     if(data.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(24),child:Center(child:Text('조건에 맞는 주차장이 없습니다.')))),
     ...data.map(tile),
    ],
    const SizedBox(height:18),const Text('서울특별시 공공데이터 · 실제 현장 안내를 우선 확인하세요.',style:TextStyle(fontSize:11,color:muted)),
   ]))),
  ]))));
 }
}
