import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const TradeNoteApp());

class TradeNoteApp extends StatelessWidget {
  const TradeNoteApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TradeNote',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0D12),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD6AD55), brightness: Brightness.dark),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const JournalHome(),
    );
  }
}

class Trade {
  final String symbol, side, entry, tp, sl, result, date, note;
  Trade({required this.symbol, required this.side, required this.entry, required this.tp,
    required this.sl, required this.result, required this.date, required this.note});
  Map<String, dynamic> toJson() => {'symbol':symbol,'side':side,'entry':entry,'tp':tp,'sl':sl,'result':result,'date':date,'note':note};
  factory Trade.fromJson(Map<String,dynamic> j) => Trade(
    symbol:j['symbol']??'XAUUSD', side:j['side']??'Buy', entry:j['entry']??'',
    tp:j['tp']??'', sl:j['sl']??'', result:j['result']??'Open',
    date:j['date']??'', note:j['note']??'');
}

class JournalHome extends StatefulWidget {
  const JournalHome({super.key});
  @override
  State<JournalHome> createState() => _JournalHomeState();
}

class _JournalHomeState extends State<JournalHome> {
  static const storageKey = 'tradenote_trades_v1';
  List<Trade> trades = [];
  bool loaded = false;
  int tab = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(storageKey);
    if (raw != null) {
      try { trades = (jsonDecode(raw) as List).map((e)=>Trade.fromJson(Map<String,dynamic>.from(e))).toList(); }
      catch (_) { trades = []; }
    }
    if (mounted) setState(()=>loaded=true);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(storageKey, jsonEncode(trades.map((e)=>e.toJson()).toList()));
  }

  int get wins => trades.where((t)=>t.result=='TP').length;
  int get losses => trades.where((t)=>t.result=='SL').length;
  int get closed => wins+losses;
  double get winRate => closed==0 ? 0 : wins*100/closed;

  Future<void> _addTrade() async {
    final t = await showDialog<Trade>(context: context, builder: (_) => const AddTradeDialog());
    if (t != null) {
      setState(()=>trades.insert(0,t));
      await _save();
    }
  }

  Future<void> _deleteTrade(int index) async {
    setState(()=>trades.removeAt(index));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const Scaffold(body: Center(child:CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: const Text('TradeNote', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .4)),
        actions: [IconButton(tooltip:'راهنما', onPressed:()=>showAboutDialog(context:context, applicationName:'TradeNote', applicationVersion:'0.1.0', children:[const Text('ژورنال آفلاین معاملات. اطلاعات روی همین دستگاه ذخیره می‌شود.')]), icon:const Icon(Icons.info_outline))],
      ),
      body: SafeArea(child: tab==0 ? _dashboard() : _archive()),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:_addTrade, icon:const Icon(Icons.add), label:const Text('ثبت معامله'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex:tab, onDestinationSelected:(v)=>setState(()=>tab=v),
        destinations:const [
          NavigationDestination(icon:Icon(Icons.dashboard_outlined), selectedIcon:Icon(Icons.dashboard), label:'داشبورد'),
          NavigationDestination(icon:Icon(Icons.receipt_long_outlined), selectedIcon:Icon(Icons.receipt_long), label:'آرشیو'),
        ],
      ),
    );
  }

  Widget _dashboard() => ListView(
    padding:const EdgeInsets.all(16), children:[
      Container(
        padding:const EdgeInsets.all(20),
        decoration:BoxDecoration(
          gradient:const LinearGradient(colors:[Color(0xFF242018),Color(0xFF15171D)], begin:Alignment.topLeft,end:Alignment.bottomRight),
          border:Border.all(color:const Color(0xFF55472A)), borderRadius:BorderRadius.circular(22)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
          const Text('عملکرد معاملاتی', style:TextStyle(color:Colors.white70)),
          const SizedBox(height:10),
          Text('${winRate.toStringAsFixed(1)}%', style:const TextStyle(fontSize:38,fontWeight:FontWeight.bold,color:Color(0xFFE0BD6A))),
          const Text('Win Rate', style:TextStyle(color:Colors.white54)),
          const SizedBox(height:16),
          Row(children:[
            _smallStat('کل معاملات','${trades.length}'),
            const SizedBox(width:22), _smallStat('TP','$wins'),
            const SizedBox(width:22), _smallStat('SL','$losses'),
          ])
        ]),
      ),
      const SizedBox(height:22),
      const Text('آخرین معاملات',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
      const SizedBox(height:10),
      if(trades.isEmpty) _empty() else ...trades.take(5).map((t)=>_tradeCard(t, trades.indexOf(t))),
      const SizedBox(height:80),
    ]);

  Widget _smallStat(String label,String value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(value,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
    Text(label,style:const TextStyle(color:Colors.white54,fontSize:12)),
  ]);

  Widget _archive()=>ListView(
    padding:const EdgeInsets.fromLTRB(16,12,16,90),
    children:[
      Text('آرشیو معاملات (${trades.length})',style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
      const SizedBox(height:12),
      if(trades.isEmpty) _empty() else ...List.generate(trades.length,(i)=>_tradeCard(trades[i],i)),
    ]);

  Widget _empty()=>Container(
    padding:const EdgeInsets.all(26), decoration:BoxDecoration(color:const Color(0xFF151820),borderRadius:BorderRadius.circular(18)),
    child:const Column(children:[Icon(Icons.candlestick_chart,size:42,color:Color(0xFFD6AD55)),SizedBox(height:12),
      Text('هنوز معامله‌ای ثبت نشده',style:TextStyle(fontWeight:FontWeight.bold)),
      SizedBox(height:6),Text('اولین نقطه معاملاتی خودت را ثبت کن.',style:TextStyle(color:Colors.white54),textAlign:TextAlign.center)]),
  );

  Widget _tradeCard(Trade t,int index) {
    final isBuy=t.side=='Buy';
    final color=t.result=='TP'?Colors.greenAccent:t.result=='SL'?Colors.redAccent:Colors.orangeAccent;
    return Card(
      color:const Color(0xFF151820), margin:const EdgeInsets.only(bottom:10),
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)),
      child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
        Row(children:[
          Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:isBuy?Colors.green.withOpacity(.15):Colors.red.withOpacity(.15),borderRadius:BorderRadius.circular(8)),
            child:Text(t.side=='Buy'?'BUY':'SELL',style:TextStyle(color:isBuy?Colors.greenAccent:Colors.redAccent,fontWeight:FontWeight.bold))),
          const SizedBox(width:10),Text(t.symbol,style:const TextStyle(fontWeight:FontWeight.bold)),
          const Spacer(),Text(t.result=='TP'?'TP hit':t.result=='SL'?'SL hit':'باز',style:TextStyle(color:color,fontWeight:FontWeight.w600)),
          PopupMenuButton<String>(onSelected:(v){if(v=='delete')_deleteTrade(index);},itemBuilder:(_)=>const [PopupMenuItem(value:'delete',child:Text('حذف معامله'))]),
        ]),
        const SizedBox(height:12),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          _price('Entry',t.entry),_price('TP',t.tp),_price('SL',t.sl),
        ]),
        if(t.date.isNotEmpty || t.note.isNotEmpty) ...[
          const SizedBox(height:10),Align(alignment:Alignment.centerRight,child:Text('${t.date}${t.note.isNotEmpty?' • ${t.note}':''}',style:const TextStyle(color:Colors.white54,fontSize:12),maxLines:2,overflow:TextOverflow.ellipsis))
        ]
      ])));
  }
  Widget _price(String label,String value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(label,style:const TextStyle(color:Colors.white54,fontSize:11)),
    const SizedBox(height:4),Text(value.isEmpty?'—':value,style:const TextStyle(fontWeight:FontWeight.w600)),
  ]);
}

class AddTradeDialog extends StatefulWidget {
  const AddTradeDialog({super.key});
  @override
  State<AddTradeDialog> createState()=>_AddTradeDialogState();
}
class _AddTradeDialogState extends State<AddTradeDialog> {
  final symbol=TextEditingController(text:'XAUUSD');
  final entry=TextEditingController(), tp=TextEditingController(), sl=TextEditingController(), note=TextEditingController();
  String side='Buy', result='Open';
  final formKey=GlobalKey<FormState>();
  @override
  void dispose(){symbol.dispose();entry.dispose();tp.dispose();sl.dispose();note.dispose();super.dispose();}
  String today(){final d=DateTime.now();return '${d.year}/${d.month.toString().padLeft(2,'0')}/${d.day.toString().padLeft(2,'0')}';}
  @override
  Widget build(BuildContext context)=>AlertDialog(
    backgroundColor:const Color(0xFF171A22), title:const Text('ثبت معامله جدید'),
    content:SingleChildScrollView(child:Form(key:formKey,child:Column(mainAxisSize:MainAxisSize.min,children:[
      TextFormField(controller:symbol,decoration:const InputDecoration(labelText:'نماد (Symbol)'),validator:(v)=>v==null||v.trim().isEmpty?'نماد را وارد کن':null),
      const SizedBox(height:8),
      DropdownButtonFormField<String>(value:side,decoration:const InputDecoration(labelText:'نوع معامله'),items:const [DropdownMenuItem(value:'Buy',child:Text('Buy / خرید')),DropdownMenuItem(value:'Sell',child:Text('Sell / فروش'))],onChanged:(v)=>setState(()=>side=v??'Buy')),
      _field(entry,'Entry / نقطه ورود'),_field(tp,'TP / حد سود'),_field(sl,'SL / حد ضرر'),
      DropdownButtonFormField<String>(value:result,decoration:const InputDecoration(labelText:'نتیجه معامله'),items:const [DropdownMenuItem(value:'Open',child:Text('باز / هنوز نتیجه نداده')),DropdownMenuItem(value:'TP',child:Text('TP hit')),DropdownMenuItem(value:'SL',child:Text('SL hit'))],onChanged:(v)=>setState(()=>result=v??'Open')),
      _field(note,'یادداشت (اختیاری)',required:false),
    ]))),
    actions:[
      TextButton(onPressed:()=>Navigator.pop(context),child:const Text('لغو')),
      FilledButton(onPressed:(){
        if(formKey.currentState!.validate()){
          Navigator.pop(context,Trade(symbol:symbol.text.trim().toUpperCase(),side:side,entry:entry.text.trim(),tp:tp.text.trim(),sl:sl.text.trim(),result:result,date:today(),note:note.text.trim()));
        }
      },child:const Text('ذخیره')),
    ],
  );
  Widget _field(TextEditingController c,String label,{bool required=true})=>Padding(
    padding:const EdgeInsets.only(top:8),child:TextFormField(controller:c,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:label),
      validator:(v)=>required&&(v==null||v.trim().isEmpty)?'این فیلد را وارد کن':null));
}
