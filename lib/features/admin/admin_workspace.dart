import 'package:material_ui/material_ui.dart';
import '../../core/widgets/petcare_glass_dock.dart';
import 'admin_demo_repository.dart';

const _rust=Color(0xFFBE462D),_paper=Color(0xFFFAF8F5),_ink=Color(0xFF351D15),_muted=Color(0xFF78655D),_line=Color(0xFFE4D9D2);
String _money(num value)=>'EGP ${value.toStringAsFixed(2)}';
class AdminWorkspace extends StatefulWidget {
  const AdminWorkspace({super.key,required this.onExit});
  final VoidCallback onExit;
  @override State<AdminWorkspace> createState()=>_AdminWorkspaceState();
}
class _AdminWorkspaceState extends State<AdminWorkspace> {
  final _repo=AdminDemoRepository();
  AdminDemoData? _data;
  bool _loading=true,_busy=false;
  String? _error;
  int _tab=0;
  String _filter='All';
  final _search=TextEditingController();
  AdminDemoData get d=>_data!;
  @override void initState(){super.initState();_load();}
  @override void dispose(){_search.dispose();super.dispose();}
  Future<void> _load() async {
    try{final value=await _repo.load();if(mounted)setState((){_data=value;_loading=false;_error=null;});}
    catch(_){if(mounted)setState((){_loading=false;_error='Could not load local demo data.';});}
  }
  Future<bool> _change(void Function(AdminDemoData) update) async {
    if(_busy)return false;
    setState(()=>_busy=true);
    try{final next=d.copy();update(next);await _repo.save(next);if(mounted)setState(()=>_data=next);return true;}
    catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not save the local change.')));return false;}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  void _select(int i){setState((){_tab=i;_filter='All';_search.clear();});}
  @override Widget build(BuildContext context){
    if(_loading)return const Scaffold(backgroundColor:_paper,body:Center(child:CircularProgressIndicator()));
    if(_error!=null)return Scaffold(body:SafeArea(child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(_error!),FilledButton(onPressed:_load,child:const Text('Retry')),TextButton(onPressed:widget.onExit,child:const Text('Exit demo'))]))));
    return Scaffold(backgroundColor:_paper,body:SafeArea(child:PetCareDockLayout(resetToken:_tab,content:ListView(key:ValueKey(_tab),padding:const EdgeInsets.fromLTRB(20,16,20,145),children:[
      Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('PETCARE / ADMIN',style:TextStyle(color:_rust,fontSize:11,letterSpacing:1.4,fontWeight:FontWeight.w800)),const SizedBox(height:6),_title(['Overview','Verification','People','Operations','Settings'][_tab],size:29)])),IconButton(tooltip:'Exit admin demo',onPressed:_busy?null:widget.onExit,icon:const Icon(Icons.logout,color:_ink))]),
      const SizedBox(height:12),_notice('DEMO MODE · Fictional records only. No server permissions or real approvals.'),const SizedBox(height:12),
      if(_tab==0)..._home() else if(_tab==1)..._records(['Clinic','Store','Doctor','Adoption'],['All','Pending','Approved','Rejected']) else if(_tab==2)..._records(['User'],['All','Active','Suspended']) else if(_tab==3)..._records(['Booking','Order','Complaint'],['All','Booking','Order','Complaint','Completed','Open','In review']) else ..._settings(),
    ]),navigation:PetCareGlassDock(selected:_tab,onSelect:_busy?null:_select,keyPrefix:'admin',icons:const [Icons.home_rounded,Icons.verified_user_outlined,Icons.people_outline,Icons.receipt_long,Icons.settings_outlined],labels:const ['Home','Verify','People','Operations','Settings']))));
  }
  List<Widget> _home()=>[
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:_rust,borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Platform workspace',style:TextStyle(color:Colors.white70)),const SizedBox(height:8),const Text('PetCare Control Center',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.w800)),const SizedBox(height:10),Text('${d.pending} sample requests waiting for review',style:const TextStyle(color:Colors.white)),const SizedBox(height:8),FilledButton.tonal(onPressed:()=>_select(1),child:const Text('Review requests'))])),const SizedBox(height:14),
    Row(children:[Expanded(child:_metric('Users','${d.items.where((x)=>x.kind=='User').length}')),const SizedBox(width:10),Expanded(child:_metric('Pending reviews','${d.pending}'))]),
    Row(children:[Expanded(child:_metric('Completed volume',_money(d.completedVolume))),const SizedBox(width:10),Expanded(child:_metric('Sample commission',_money(d.commission)))]),
    _title('Platform activity'),const SizedBox(height:10),for(final kind in ['Clinic','Store','Doctor','Adoption','Booking','Order','Complaint']) _card([Row(children:[Expanded(child:_title(kind,size:15)),Text('${d.items.where((x)=>x.kind==kind).length}',style:const TextStyle(color:_rust,fontWeight:FontWeight.w800))])]),
  ];
  List<Widget> _records(List<String> kinds,List<String> filters){
    final q=_search.text.trim().toLowerCase();
    final items=d.items.where((x)=>kinds.contains(x.kind)&&(_filter=='All'||x.status==_filter||x.kind==_filter)&&('${x.title} ${x.detail} ${x.id}'.toLowerCase().contains(q))).toList();
    return [TextField(controller:_search,onChanged:(_)=>setState((){}),decoration:const InputDecoration(labelText:'Search records',prefixIcon:Icon(Icons.search))),const SizedBox(height:12),Wrap(spacing:8,runSpacing:6,children:[for(final f in filters)ChoiceChip(label:Text(f),selected:_filter==f,onSelected:(_)=>setState(()=>_filter=f))]),const SizedBox(height:12),if(items.isEmpty)_card([_sub('No matching records')]),for(final item in items)_card([Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_sub('${item.kind} · ${item.id}'),_title(item.title),_sub(item.detail),_sub('Status: ${item.status}'),if(item.amount>0)_sub(_money(item.amount))])),IconButton(tooltip:'Open ${item.id}',onPressed:_busy?null:()=>_detail(item.id),icon:const Icon(Icons.chevron_right,color:_rust))])])];
  }
  Future<void> _detail(String id) async {
    final item=d.items.firstWhere((x)=>x.id==id);
    final result=await Navigator.of(context).push<List<String>>(MaterialPageRoute(builder:(_)=>_AdminDetail(item:item)));
    if(!mounted||result==null)return;
    await _change((x)=>x.transition(id,result[0],result[1]));
  }
  List<Widget> _settings()=>[
    _card([_title('Commission settings'),_sub('Sample rate: ${d.rate}%'),_sub('Completed orders and appointments only. Adoption is excluded.'),_sub('Estimated local commission: ${_money(d.commission)}'),const SizedBox(height:10),FilledButton(onPressed:_busy?null:_editRate,child:const Text('Change sample rate'))]),
    _card([_title('Activity log'),if(d.audit.isEmpty)_sub('No local decisions yet.'),for(final entry in d.audit.take(30))Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Text(entry,style:const TextStyle(color:_muted)))]),
    _card([_title('Access & system'),_sub('This workspace is available only in a debug build with an explicit launch flag. Production admin sign-in, role assignment, server permissions, real verification documents and system monitoring are not connected.'),const SizedBox(height:10),OutlinedButton(onPressed:_busy?null:widget.onExit,child:const Text('Exit demo'))]),
  ];
  Future<void> _editRate() async {
    final result=await Navigator.of(context).push<double>(MaterialPageRoute(builder:(_)=>_RateEditor(initial:d.rate)));
    if(mounted&&result!=null)await _change((x)=>x.updateRate(result));
  }
}
class _AdminDetail extends StatefulWidget {
  const _AdminDetail({required this.item});
  final AdminDemoItem item;
  @override State<_AdminDetail> createState()=>_AdminDetailState();
}
class _AdminDetailState extends State<_AdminDetail>{
  final _reason=TextEditingController();
  bool _invalid=false;
  @override void dispose(){_reason.dispose();super.dispose();}
  @override Widget build(BuildContext context){final item=widget.item;return Scaffold(backgroundColor:_paper,appBar:AppBar(title:const Text('Record details')),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[_notice('Fictional record. Decisions affect local sample data only.'),_card([_title(item.title,size:24),_sub('${item.kind} · ${item.id}'),_sub(item.detail),_sub('Current status: ${item.status}'),if(item.amount>0)_sub(_money(item.amount))]),if(item.actions.isNotEmpty)...[TextField(controller:_reason,maxLines:3,keyboardType:TextInputType.multiline,textInputAction:TextInputAction.newline,decoration:InputDecoration(labelText:'Decision reason',errorText:_invalid?'Enter a reason':null)),const SizedBox(height:12),for(final next in item.actions)Padding(padding:const EdgeInsets.only(bottom:10),child:FilledButton(onPressed:(){if(_reason.text.trim().isEmpty){setState(()=>_invalid=true);return;}Navigator.pop(context,[next,_reason.text.trim()]);},child:Text(next)))]else _sub('Read-only record.')])));}
}
class _RateEditor extends StatefulWidget {
  const _RateEditor({required this.initial});
  final double initial;
  @override State<_RateEditor> createState()=>_RateEditorState();
}
class _RateEditorState extends State<_RateEditor>{
  late final _controller=TextEditingController(text:widget.initial.toString());
  bool _invalid=false;
  @override void dispose(){_controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Sample commission')),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[TextField(controller:_controller,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:'Rate (%)',errorText:_invalid?'Enter a rate between 0 and 100':null)),const SizedBox(height:12),FilledButton(onPressed:(){final value=double.tryParse(_controller.text.trim());if(value==null||!value.isFinite||value<0||value>100){setState(()=>_invalid=true);return;}Navigator.pop(context,value);},child:const Text('Save sample rate'))])));
}
Widget _title(String s,{double size=18})=>Text(s,style:TextStyle(color:_ink,fontSize:size,fontWeight:FontWeight.w800));
Widget _sub(String s)=>Padding(padding:const EdgeInsets.only(top:5),child:Text(s,style:const TextStyle(color:_muted,fontSize:13,height:1.45)));
Widget _card(List<Widget> children)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Material(color:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),side:const BorderSide(color:_line)),child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:children))));
Widget _metric(String label,String value)=>_card([_title(value,size:19),_sub(label)]);
Widget _notice(String s)=>Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:const Color(0xFFF7E5DC),borderRadius:BorderRadius.circular(14)),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.info_outline,color:_rust,size:19),const SizedBox(width:8),Expanded(child:Text(s,style:const TextStyle(color:_ink,fontSize:12,height:1.4)))]));
