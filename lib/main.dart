import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(SokoMboleaApp(prefs: prefs));
}

class Lot {
  Lot({required this.id, required this.name, required this.category, required this.batch, required this.qty, required this.unit, required this.price, required this.expiry});
  final String id, name, category, batch, unit;
  double qty, price;
  DateTime expiry;
  String get status {
    final days = expiry.difference(DateTime.now()).inDays;
    return days < 0 ? 'Expired' : days <= 90 ? 'Near Expiry' : 'Fresh';
  }
  Map<String,dynamic> toJson() => {'id':id,'name':name,'category':category,'batch':batch,'qty':qty,'unit':unit,'price':price,'expiry':expiry.toIso8601String()};
  factory Lot.fromJson(Map<String,dynamic> j) => Lot(id:j['id'],name:j['name'],category:j['category'],batch:j['batch'],qty:(j['qty'] as num).toDouble(),unit:j['unit'],price:(j['price'] as num).toDouble(),expiry:DateTime.parse(j['expiry']));
}

class Entry {
  Entry(this.amount,this.isPayment,this.note,this.date);
  final double amount;
  final bool isPayment;
  final String note;
  final DateTime date;
  Map<String,dynamic> toJson()=>{'amount':amount,'payment':isPayment,'note':note,'date':date.toIso8601String()};
  factory Entry.fromJson(Map<String,dynamic> j)=>Entry((j['amount'] as num).toDouble(),j['payment'],j['note'],DateTime.parse(j['date']));
}
class Farmer {
  Farmer({required this.id,required this.name,required this.phone,required this.zone,required this.due,required this.limit,required this.entries});
  final String id,name,phone,zone;
  DateTime due;
  double limit;
  final List<Entry> entries;
  double get balance=>entries.fold(0.0,(s,e)=>s+(e.isPayment?-e.amount:e.amount));
  Map<String,dynamic> toJson()=>{'id':id,'name':name,'phone':phone,'zone':zone,'due':due.toIso8601String(),'limit':limit,'entries':entries.map((e)=>e.toJson()).toList()};
  factory Farmer.fromJson(Map<String,dynamic> j)=>Farmer(id:j['id'],name:j['name'],phone:j['phone'],zone:j['zone'],due:DateTime.parse(j['due']),limit:(j['limit'] as num).toDouble(),entries:(j['entries'] as List).map((e)=>Entry.fromJson(Map<String,dynamic>.from(e))).toList());
}

class SokoMboleaApp extends StatefulWidget {
  const SokoMboleaApp({super.key,required this.prefs});
  final SharedPreferences prefs;
  @override State<SokoMboleaApp> createState()=>_SokoMboleaAppState();
}
class _SokoMboleaAppState extends State<SokoMboleaApp> {
  final lots=<Lot>[];
  final farmers=<Farmer>[];
  int tab=0;
  bool admin=true;
  int theme=0;
  bool ready=false;
  final fmt=NumberFormat.currency(locale:'en_KE',symbol:'KES ',decimalDigits:0);
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    try {
      final a=widget.prefs.getString('stock_v1'), b=widget.prefs.getString('farmers_v1');
      if(a!=null) lots.addAll((jsonDecode(a) as List).map((e)=>Lot.fromJson(Map<String,dynamic>.from(e))));
      if(b!=null) farmers.addAll((jsonDecode(b) as List).map((e)=>Farmer.fromJson(Map<String,dynamic>.from(e))));
    } catch (_) {}
    if(lots.isEmpty && farmers.isEmpty) {
      lots.addAll([
        Lot(id:'l1',name:'DAP Fertilizer 50kg',category:'Planting Fertilizer',batch:'DAP-KE-2408',qty:34,unit:'bag',price:4500,expiry:DateTime.now().add(const Duration(days:480))),
        Lot(id:'l2',name:'Hybrid Maize Seed 2kg',category:'Certified Seeds',batch:'HMS-1182',qty:18,unit:'packet',price:620,expiry:DateTime.now().add(const Duration(days:54))),
        Lot(id:'l3',name:'CAN Top Dressing 50kg',category:'Top Dressing',batch:'CAN-0901',qty:12,unit:'bag',price:3650,expiry:DateTime.now().subtract(const Duration(days:12))),
      ]);
      farmers.add(Farmer(id:'f1',name:'Mary Wanjiku',phone:'07•• ••• 218',zone:'Kamakwa',due:DateTime.now().add(const Duration(days:80)),limit:30000,entries:[Entry(12500,false,'DAP + maize seed',DateTime.now()),Entry(3000,true,'Cash repayment',DateTime.now())]));
    }
    ready=true; await _save(); if(mounted)setState((){});
  }
  Future<void> _save() async {
    await widget.prefs.setString('stock_v1',jsonEncode(lots.map((e)=>e.toJson()).toList()));
    await widget.prefs.setString('farmers_v1',jsonEncode(farmers.map((e)=>e.toJson()).toList()));
  }
  double get credit=>farmers.fold(0.0,(s,f)=>s+f.balance);
  double get valuation=>lots.fold(0.0,(s,l)=>s+l.qty*l.price);
  ThemeData _theme(bool light) {
    final seed=theme==2?const Color(0xFFFFC857):const Color(0xFF39D39A);
    return ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:seed,brightness:light?Brightness.light:Brightness.dark,surface:light?const Color(0xFFF8FBF7):const Color(0xFF15251F)),scaffoldBackgroundColor:light?const Color(0xFFEFF5EF):const Color(0xFF0A1511),cardTheme:CardThemeData(color:light?Colors.white.withValues(alpha:.9):const Color(0xFF172922).withValues(alpha:.9),elevation:0),inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:light?const Color(0xFFF0F5F0):Colors.white.withValues(alpha:.06),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none)));
  }
  @override Widget build(BuildContext context) {
    final light=theme==1;
    final pages=[_inputs(),_estimator(),_credit(),_settings()];
    return MaterialApp(debugShowCheckedModeBanner:false,title:'SokoMbolea',theme:_theme(light),darkTheme:_theme(false),themeMode:light?ThemeMode.light:ThemeMode.dark,home:Scaffold(
      appBar:AppBar(title:const Row(children:[Icon(Icons.grass,color:Color(0xFF39D39A)),SizedBox(width:9),Text('SokoMbolea',style:TextStyle(fontWeight:FontWeight.w800))]),actions:[PopupMenuButton<bool>(onSelected:(v)=>setState(()=>admin=v),itemBuilder:(_)=>const [PopupMenuItem(value:true,child:Text('Agrovet Owner / Admin')),PopupMenuItem(value:false,child:Text('Counter Attendant / Staff'))],child:Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Row(children:[Icon(admin?Icons.admin_panel_settings:Icons.storefront),const SizedBox(width:5),Text(admin?'Admin':'Staff'),const Icon(Icons.arrow_drop_down)])))]),
      body:ready?AnimatedSwitcher(duration:const Duration(milliseconds:250),child:KeyedSubtree(key:ValueKey(tab),child:pages[tab])):const Center(child:CircularProgressIndicator()),
      bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.inventory_2_outlined),label:'Inputs'),NavigationDestination(icon:Icon(Icons.calculate_outlined),label:'Dosage Calc'),NavigationDestination(icon:Icon(Icons.people_outline),label:'Farmer Credit'),NavigationDestination(icon:Icon(Icons.settings_outlined),label:'Settings')]),
    ));
  }
  Widget _pageTitle(String title,String subtitle)=>Padding(padding:const EdgeInsets.only(bottom:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:27,fontWeight:FontWeight.w800)),const SizedBox(height:4),Text(subtitle,style:TextStyle(color:Theme.of(context).hintColor))]));
  Widget _glass(Widget child)=>ClipRRect(borderRadius:BorderRadius.circular(19),child:Container(width:double.infinity,padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Theme.of(context).cardTheme.color,borderRadius:BorderRadius.circular(19),border:Border.all(color:Theme.of(context).dividerColor.withValues(alpha:.15))),child:child));
  Widget _metric(String title,String value,IconData icon,Color color)=>_glass(Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Icon(icon,color:color),const SizedBox(height:9),FittedBox(child:Text(value,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800))),Text(title,style:const TextStyle(fontSize:12))]));
  Widget _inputs()=>ListView(padding:const EdgeInsets.all(18),children:[
    _pageTitle('Store overview','Monitor stock, batches and expiry exposure.'),
    GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:1.65,children:[
      _metric('Stock units',lots.fold(0.0,(s,l)=>s+l.qty).toStringAsFixed(0),Icons.inventory_2,Colors.teal),
      _metric('Retail valuation',fmt.format(valuation),Icons.payments,Colors.amber),
      _metric('Near expiry',lots.where((l)=>l.status=='Near Expiry').length.toString(),Icons.hourglass_bottom,Colors.orange),
      _metric('Expired batches',lots.where((l)=>l.status=='Expired').length.toString(),Icons.warning_amber,Colors.red),
    ]),
    const SizedBox(height:22),Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[const Text('Input stock ledger',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),FilledButton.icon(onPressed:_addLot,icon:const Icon(Icons.add),label:const Text('Receive'))]),
    const SizedBox(height:10),...lots.map((l)=>Padding(padding:const EdgeInsets.only(bottom:10),child:_glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text(l.name,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))),_badge(l.status)]),
      const SizedBox(height:5),Text(l.category+' • Batch '+l.batch),const SizedBox(height:8),
      Wrap(spacing:15,runSpacing:5,children:[Text('Qty: '+l.qty.toStringAsFixed(0)+' '+l.unit),Text('Retail: '+fmt.format(l.price)),Text('Expiry: '+DateFormat.yMMMd().format(l.expiry))]),
      Row(mainAxisAlignment:MainAxisAlignment.end,children:[
        TextButton.icon(onPressed:()=>_adjust(l,-1),icon:const Icon(Icons.remove),label:const Text('Issue')),
        TextButton.icon(onPressed:()=>_adjust(l,1),icon:const Icon(Icons.add),label:const Text('Receive')),
        if(admin)IconButton(onPressed:()async{lots.remove(l);await _save();setState((){});},icon:const Icon(Icons.delete_outline)),
      ]),
    ])))),
  ]);
  Widget _badge(String s){final c=s=='Fresh'?Colors.green:s=='Expired'?Colors.red:Colors.orange;return Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:c.withValues(alpha:.15),borderRadius:BorderRadius.circular(20)),child:Text(s,style:TextStyle(color:c,fontWeight:FontWeight.bold,fontSize:11)));}
  Future<void> _adjust(Lot l,double d)async{l.qty=(l.qty+d).clamp(0,1000000).toDouble();await _save();setState((){});}
  Future<void> _addLot()async{
    final n=TextEditingController(),b=TextEditingController(),q=TextEditingController(text:'10'),p=TextEditingController(text:'500');String cat='Certified Seeds';DateTime exp=DateTime.now().add(const Duration(days:365));
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,sd)=>AlertDialog(title:const Text('Receive stock lot'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:n,decoration:const InputDecoration(labelText:'Product name')),const SizedBox(height:9),
      DropdownButtonFormField<String>(value:cat,decoration:const InputDecoration(labelText:'Category'),items:const ['Planting Fertilizer','Top Dressing','Certified Seeds','Crop Protection','Animal Feeds'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>sd(()=>cat=v??cat)),
      const SizedBox(height:9),TextField(controller:b,decoration:const InputDecoration(labelText:'Batch number')),const SizedBox(height:9),
      TextField(controller:q,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Quantity')),const SizedBox(height:9),
      TextField(controller:p,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Retail price (KES)')),
      TextButton(onPressed:()async{final d=await showDatePicker(context:ctx,firstDate:DateTime(2020),lastDate:DateTime(2040),initialDate:exp);if(d!=null)sd(()=>exp=d);},child:Text('Expiry: '+DateFormat.yMMMd().format(exp))),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))])));
    if(ok==true&&n.text.trim().isNotEmpty&&b.text.trim().isNotEmpty){lots.insert(0,Lot(id:DateTime.now().microsecondsSinceEpoch.toString(),name:n.text.trim(),category:cat,batch:b.text.trim(),qty:double.tryParse(q.text)??0,unit:'unit',price:double.tryParse(p.text)??0,expiry:exp));await _save();setState((){});}
  }
  Widget _estimator(){
    final acres=TextEditingController(text:'2'),seed=TextEditingController(text:'10'),fert=TextEditingController(text:'2'),seedPrice=TextEditingController(text:'650'),fertPrice=TextEditingController(text:'4500');
    return _EstimatorPage(fmt:fmt,glass:_glass,title:_pageTitle);
  }
  Widget _credit()=>_CreditPage(farmers:farmers,fmt:fmt,glass:_glass,title:_pageTitle,onChanged:()async{await _save();setState((){});},admin:admin);
  Widget _settings()=>ListView(padding:const EdgeInsets.all(18),children:[
    _pageTitle('Settings & APK center','Manage access, appearance and local data.'),
    _glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('User privileges',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
      SwitchListTile(value:admin,onChanged:(v)=>setState(()=>admin=v),title:const Text('Admin role'),subtitle:Text(admin?'Owner / Lead Agronomist access':'Counter Attendant / Store Clerk access')),
      const Text('Staff mode hides wholesale cost and destructive controls. This local role switch is a UI demonstration, not secure authentication.'),
    ])),const SizedBox(height:12),
    _glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Theme engine',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
      RadioListTile<int>(value:0,groupValue:theme,onChanged:(v)=>setState(()=>theme=v!),title:const Text('Harvest Obsidian')),
      RadioListTile<int>(value:1,groupValue:theme,onChanged:(v)=>setState(()=>theme=v!),title:const Text('Daylight Agrovet')),
      RadioListTile<int>(value:2,groupValue:theme,onChanged:(v)=>setState(()=>theme=v!),title:const Text('High-Contrast Store')),
    ])),const SizedBox(height:12),
    _glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Local storage status',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
      const ListTile(leading:Icon(Icons.offline_pin,color:Colors.green),title:Text('Offline persistence enabled'),subtitle:Text('Data stored on this device using SharedPreferences. No automatic cloud sync.')),
      Text(lots.length.toString()+' stock lots • '+farmers.length.toString()+' farmer accounts'),
    ])),const SizedBox(height:12),
    _glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Android APK',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),
      const SizedBox(height:6),const Text('After the first successful GitHub Actions release, download the latest Android package.'),
      const SizedBox(height:10),SelectableText('https://github.com/kennedy-blip/soko-mbolea/releases/download/android-latest/app-release.apk'),
      const SizedBox(height:8),FilledButton.icon(onPressed:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Open the APK release link above in your browser.'))),icon:const Icon(Icons.android),label:const Text('APK release link')),
    ])),
    const SizedBox(height:12),const Text('Dosage rates are editable planning examples. Confirm soil tests, product labels and local agronomist guidance before application.',style:TextStyle(fontSize:12)),
  ]);
}

class _EstimatorPage extends StatefulWidget {
  const _EstimatorPage({required this.fmt,required this.glass,required this.title});
  final NumberFormat fmt; final Widget Function(Widget) glass; final Widget Function(String,String) title;
  @override State<_EstimatorPage> createState()=>_EstimatorPageState();
}
class _EstimatorPageState extends State<_EstimatorPage>{
  final a=TextEditingController(text:'2'),s=TextEditingController(text:'10'),f=TextEditingController(text:'2'),sp=TextEditingController(text:'650'),fp=TextEditingController(text:'4500');String crop='Maize';
  double val(TextEditingController c)=>double.tryParse(c.text)??0;
  @override Widget build(BuildContext context){
    final kg=val(a)*val(s),bags=val(a)*val(f),total=kg*val(sp)+bags*val(fp);
    Widget field(String label,TextEditingController c)=>Padding(padding:const EdgeInsets.only(bottom:10),child:TextField(controller:c,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:label),onChanged:(_)=>setState((){})));
    Widget line(String l,String v)=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(children:[Expanded(child:Text(l)),Text(v,style:const TextStyle(fontWeight:FontWeight.bold))]));
    return ListView(padding:const EdgeInsets.all(18),children:[
      widget.title('Acreage & dosage estimator','Create a seasonal input plan using your store prices.'),
      widget.glass(Column(children:[
        DropdownButtonFormField<String>(value:crop,decoration:const InputDecoration(labelText:'Crop'),items:const ['Maize','Beans','Wheat','Potatoes','Tomatoes','Other'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>crop=v??crop)),
        const SizedBox(height:10),field('Farm acreage',a),field('Seed rate (kg / acre)',s),field('Fertilizer rate (50kg bags / acre)',f),
        const Divider(height:24),field('Seed price (KES / kg)',sp),field('Fertilizer price (KES / bag)',fp),
      ])),const SizedBox(height:14),
      widget.glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Estimated input plan',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
        line('Crop / acreage',crop+' • '+val(a).toStringAsFixed(1)+' acres'),
        line('Seed requirement',kg.toStringAsFixed(1)+' kg'),line('Fertilizer requirement',bags.toStringAsFixed(1)+' bags'),
        const Divider(),line('Estimated seasonal cost',widget.fmt.format(total)),
      ])),const SizedBox(height:12),
      const Text('Illustrative planning rates only. Not an agronomic prescription; verify seed variety, soil test, product label and local extension recommendations.',style:TextStyle(color:Colors.orange,fontSize:12)),
    ]);
  }
}

class _CreditPage extends StatefulWidget {
  const _CreditPage({required this.farmers,required this.fmt,required this.glass,required this.title,required this.onChanged,required this.admin});
  final List<Farmer> farmers;final NumberFormat fmt;final Widget Function(Widget) glass;final Widget Function(String,String) title;final VoidCallback onChanged;final bool admin;
  @override State<_CreditPage> createState()=>_CreditPageState();
}
class _CreditPageState extends State<_CreditPage>{
  final search=TextEditingController();
  @override Widget build(BuildContext context){
    final filtered=widget.farmers.where((f)=>(f.name+' '+f.zone+' '+f.phone).toLowerCase().contains(search.text.toLowerCase())).toList();
    final total=widget.farmers.fold(0.0,(s,f)=>s+f.balance);
    return ListView(padding:const EdgeInsets.all(18),children:[
      Row(children:[Expanded(child:widget.title('Farmer credit book','Seasonal tabs, harvest due dates and repayments.')),IconButton(onPressed:_addFarmer,icon:const Icon(Icons.person_add_alt_1))]),
      widget.glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Outstanding credit'),Text(widget.fmt.format(total),style:const TextStyle(fontSize:24,fontWeight:FontWeight.w800,color:Color(0xFFF4C35E))),Text(widget.farmers.length.toString()+' farmer accounts')])),
      const SizedBox(height:12),TextField(controller:search,decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search farmer or zone'),onChanged:(_)=>setState((){})),
      const SizedBox(height:12),...filtered.map((farmer)=>Padding(padding:const EdgeInsets.only(bottom:10),child:widget.glass(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Expanded(child:Text(farmer.name,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))),Text(widget.fmt.format(farmer.balance),style:const TextStyle(fontWeight:FontWeight.bold,color:Color(0xFFF4C35E)))]),
        Text(farmer.zone+' • '+farmer.phone),Text('Harvest due: '+DateFormat.yMMMd().format(farmer.due)+' • '+(farmer.due.isBefore(DateTime.now())&&farmer.balance>0?'Overdue':'On track')),
        Row(mainAxisAlignment:MainAxisAlignment.end,children:[
          TextButton(onPressed:()=>_ledger(farmer),child:const Text('Ledger')),
          FilledButton.tonalIcon(onPressed:farmer.balance>0?()=>_repay(farmer):null,icon:const Icon(Icons.payments),label:const Text('Repayment')),
        ]),
      ])))),
      if(filtered.isEmpty)const Text('No farmer accounts found.'),
    ]);
  }
  Future<void> _addFarmer()async{
    final n=TextEditingController(),p=TextEditingController(),z=TextEditingController(),amt=TextEditingController(text:'5000');
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Register farmer'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      TextField(controller:n,decoration:const InputDecoration(labelText:'Farmer name')),TextField(controller:p,decoration:const InputDecoration(labelText:'Phone')),TextField(controller:z,decoration:const InputDecoration(labelText:'Village / zone')),TextField(controller:amt,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Opening credit (KES)')),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))]));
    final amount=double.tryParse(amt.text)??0;
    if(ok==true&&n.text.trim().isNotEmpty){widget.farmers.insert(0,Farmer(id:DateTime.now().microsecondsSinceEpoch.toString(),name:n.text.trim(),phone:p.text,zone:z.text,due:DateTime.now().add(const Duration(days:120)),limit:widget.admin?amount:0,entries:amount>0?[Entry(amount,false,'Opening credit',DateTime.now())]:[]));widget.onChanged();}
  }
  Future<void> _repay(Farmer farmer)async{
    final c=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text('Repayment • '+farmer.name),content:TextField(controller:c,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Amount received (KES)')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Record'))]));
    final v=double.tryParse(c.text)??0;if(ok==true&&v>0&&v<=farmer.balance){farmer.entries.add(Entry(v,true,'Repayment',DateTime.now()));widget.onChanged();}else if(ok==true&&mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter an amount up to the outstanding balance.')));}
  }
  void _ledger(Farmer f)=>showModalBottomSheet(context:context,builder:(ctx)=>ListView(padding:const EdgeInsets.all(18),children:[
    Text(f.name+' • Ledger',style:Theme.of(context).textTheme.titleLarge),
    ...f.entries.reversed.map((e)=>ListTile(title:Text(e.note),subtitle:Text(DateFormat.yMMMd().format(e.date)),trailing:Text((e.isPayment?'−':'+')+widget.fmt.format(e.amount)))),
  ]));
}
