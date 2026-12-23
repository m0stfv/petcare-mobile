import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../core/widgets/petcare_glass_dock.dart';
import '../owner/owner_session.dart';
import 'vet_demo_store.dart';

const _rust = Color(0xFFBE462D), _paper = Color(0xFFFAF8F5), _ink = Color(0xFF351D15), _muted = Color(0xFF78655D), _line = Color(0xFFE4D9D2), _tint = Color(0xFFF7E5DC);
const _green = Color(0xFF36785B);

class VeterinarianWorkspace extends StatefulWidget {
  const VeterinarianWorkspace({super.key, required this.session, required this.onSwitch, required this.onSignOut});
  final OwnerSession session;
  final VoidCallback onSwitch;
  final Future<void> Function() onSignOut;
  @override
  State<VeterinarianWorkspace> createState() => _VeterinarianWorkspaceState();
}
class _VeterinarianWorkspaceState extends State<VeterinarianWorkspace> {
  late final VetDemoStore _store;
  final _search = TextEditingController();
  final _name = TextEditingController(), _specialty = TextEditingController(), _license = TextEditingController(), _clinic = TextEditingController();
  List<VetVisit> _visits = [];
  List<String> _days = ['Sun','Mon','Tue','Wed','Thu'];
  List<Map<String,dynamic>> _leave = [];
  String _hours = '09:00 - 17:00', _filter = 'All';
  bool _loading = true, _ready = false, _saving = false, _notificationsRead = false;
  String? _error;
  int _tab = 0;
  DateTime _day = DateTime.now();
  @override
  void initState() { super.initState(); _store = VetDemoStore(widget.session.id); _load(); }
  Future<void> _load() async {
    try {
      final d = await _store.load();
      if (!mounted) return;
      setState(() {
        _name.text = d?['name'] as String? ?? 'Dr. Alex';
        _specialty.text = d?['specialty'] as String? ?? 'Small animal care';
        _license.text = d?['license'] as String? ?? 'DEMO-001';
        _clinic.text = d?['clinic'] as String? ?? 'Happy Paws Clinic';
        _ready = d?['ready'] == true;
        _visits = d == null ? vetDemoVisits(DateTime.now()) : (d['visits'] as List).map((v) => VetVisit.fromJson(Map<String,dynamic>.from(v as Map))).toList();
        _days = (d?['days'] as List?)?.whereType<String>().toList() ?? _days;
        _hours = d?['hours'] as String? ?? _hours;
        _leave = (d?['leave'] as List?)?.map((v) => Map<String,dynamic>.from(v as Map)).toList() ?? [];
        _notificationsRead = d?['notificationsRead'] == true;
        _loading = false; _error = null;
      });
    } catch (_) { if (mounted) setState(() { _loading = false; _error = 'Unable to load the local demo. Retry to keep your saved data.'; }); }
  }
  Map<String,dynamic> _snapshot() => {'name':_name.text.trim(),'specialty':_specialty.text.trim(),'license':_license.text.trim(),'clinic':_clinic.text.trim(),'ready':_ready,'visits':_visits.map((v)=>v.toJson()).toList(),'days':_days,'hours':_hours,'leave':_leave,'notificationsRead':_notificationsRead};
  Future<bool> _save() async {
    if (_saving) return false;
    setState(()=>_saving=true);
    try { await _store.save(_snapshot()); return true; }
    catch (_) { if (mounted) _message('Could not save locally. Please try again.'); return false; }
    finally { if (mounted) setState(()=>_saving=false); }
  }
  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));
  @override
  void dispose() { for(final c in [_search,_name,_specialty,_license,_clinic]) { c.dispose(); } super.dispose(); }
  List<VetVisit> get _today => _visits.where((v)=>v.date==vetDate(DateTime.now())).toList();
  void _select(int i) => setState(() { _tab=i; _search.clear(); _filter='All'; });
  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor:_paper,body:Center(child:CircularProgressIndicator(color:_rust)));
    if (_error!=null) return Scaffold(backgroundColor:_paper,body:SafeArea(child:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(_error!),const SizedBox(height:16),_button('Retry',()=>_load()),TextButton(onPressed:widget.onSwitch,child:const Text('Switch account'))])))));
    if (!_ready) return _setup();
    return Scaffold(backgroundColor:_paper,body:SafeArea(child:PetCareDockLayout(resetToken:_tab,
      content:ListView(key:ValueKey(_tab),padding:const EdgeInsets.fromLTRB(20,16,20,122),children:[
        _header(['Overview','Schedule','Patients','Reports','Profile'][_tab]), const SizedBox(height:16),
        if(_tab==0) ..._home() else if(_tab==1) ..._schedule() else if(_tab==2) ..._patients() else if(_tab==3) ..._reports() else ..._profile(),
      ]),navigation:PetCareGlassDock(selected:_tab,onSelect:_select,keyPrefix:'vet',icons:const [Icons.home_rounded,Icons.calendar_month_outlined,Icons.pets_rounded,Icons.assignment_outlined,Icons.person_outline],labels:const ['Home','Schedule','Patients','Reports','Profile']))));
  }
  Widget _header(String title) => Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('PETCARE / VETERINARIAN',style:TextStyle(color:_rust,fontSize:10,letterSpacing:1.5,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text(title,style:const TextStyle(color:_ink,fontSize:28,fontWeight:FontWeight.w800))])),IconButton(tooltip:'Notifications',onPressed:_notifications,icon:Icon(_notificationsRead?Icons.notifications_none:Icons.notifications_active_outlined,color:_rust)),IconButton(tooltip:'Switch account',onPressed:widget.onSwitch,icon:const Icon(Icons.swap_horiz_rounded,color:_ink))]);
  Widget _setup() => Scaffold(backgroundColor:_paper,body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[Row(children:[IconButton(onPressed:widget.onSwitch,icon:const Icon(Icons.arrow_back)),const Spacer(),_pill('DEMO WORKSPACE',_rust)]),const SizedBox(height:16),const Icon(Icons.medical_services_outlined,color:_rust,size:52),const SizedBox(height:20),_title('Set up your\nvet workspace',size:32),_sub('Create a fictional profile and explore the doctor workflow.'),const SizedBox(height:22),_card([_title('Professional details'),const SizedBox(height:12),_field('Doctor name',_name),_field('Specialty',_specialty),_field('Sample license ID',_license)]),const SizedBox(height:14),_card([_title('Clinic invitation'),_sub('Use a sample clinic name for this local preview.'),const SizedBox(height:12),_field('Clinic name / invitation',_clinic)]),const SizedBox(height:14),_notice('Preview only. No invitation, license verification or professional permission is created. Use fictional information.'),const SizedBox(height:18),_button(_saving?'Saving...':'Open demo workspace',_saving?null:() async { if ([_name,_specialty,_license,_clinic].any((c)=>c.text.trim().isEmpty)) { _message('Complete all fields.');return; } setState(()=>_ready=true); if(!await _save() && mounted) setState(()=>_ready=false); }),TextButton(onPressed:widget.onSwitch,child:const Text('Switch account'))])));
  List<Widget> _home() => [
    _notice('DEMO MODE · Fictional patients and local records only.'),const SizedBox(height:16),
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:_rust,borderRadius:BorderRadius.circular(24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(DateFormat('EEEE, d MMMM').format(DateTime.now()),style:const TextStyle(color:Color(0xFFFFDED2),fontSize:13)),const SizedBox(height:8),Text('Hello, ${_name.text}',style:const TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w800)),const SizedBox(height:6),Text(_clinic.text,style:const TextStyle(color:Colors.white70)),const SizedBox(height:16),Text('${_today.where((v)=>!v.isFinal).length} visits remaining today',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),const SizedBox(height:12),FilledButton.tonal(onPressed:()=>_select(1),child:const Text('View schedule'))])),const SizedBox(height:16),
    Row(children:[Expanded(child:_metric('Today',_today.length,Icons.calendar_today)),const SizedBox(width:10),Expanded(child:_metric('Completed',_today.where((v)=>v.isFinal).length,Icons.task_alt))]),const SizedBox(height:10),Row(children:[Expanded(child:_metric('In progress',_today.where((v)=>v.status=='In progress').length,Icons.monitor_heart_outlined)),const SizedBox(width:10),Expanded(child:_metric('Reports',_visits.where((v)=>v.hasReport).length,Icons.description_outlined))]),const SizedBox(height:22),_title('Today’s appointments'),const SizedBox(height:10),if(_today.isEmpty) _empty('No appointments today.'),for(final v in _today) _visitTile(v),const SizedBox(height:10),_card([_title('Quick actions'),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.pets,color:_rust),title:const Text('Patient directory'),trailing:const Icon(Icons.chevron_right),onTap:()=>_select(2)),ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.event_available,color:_rust),title:const Text('Request leave'),trailing:const Icon(Icons.chevron_right),onTap:_leavePage)])];
  List<Widget> _schedule() {
    final start=DateTime(_day.year,_day.month,_day.day-_day.weekday%7);
    final week=List.generate(7,(i)=>start.add(Duration(days:i)));
    final items=_visits.where((v)=>v.date==vetDate(_day)&&(_filter=='All'||v.status==_filter));
    return [_card([Row(children:[IconButton(tooltip:'Previous week',onPressed:()=>setState(()=>_day=_day.subtract(const Duration(days:7))),icon:const Icon(Icons.chevron_left)),Expanded(child:Text(DateFormat('MMMM yyyy').format(_day),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800,color:_ink))),IconButton(tooltip:'Next week',onPressed:()=>setState(()=>_day=_day.add(const Duration(days:7))),icon:const Icon(Icons.chevron_right))]),Row(children:[for(final d in week) Expanded(child:InkWell(borderRadius:BorderRadius.circular(20),onTap:()=>setState(()=>_day=d),child:Column(children:[Text(DateFormat('EEE').format(d),style:const TextStyle(color:_muted,fontSize:10)),const SizedBox(height:6),CircleAvatar(radius:17,backgroundColor:vetDate(d)==vetDate(_day)?_rust:_tint,child:Text('${d.day}',style:TextStyle(color:vetDate(d)==vetDate(_day)?Colors.white:_rust,fontSize:12,fontWeight:FontWeight.w700)))])))])]),const SizedBox(height:12),_filters(['All','Scheduled','In progress','Completed']),const SizedBox(height:12),_title(DateFormat('EEEE, d MMM').format(_day)),const SizedBox(height:10),if(items.isEmpty) _empty('No visits match this day or filter.'),for(final v in items) _visitTile(v),const SizedBox(height:14),_card([_title('Working hours'),_sub(_days.join(' · ')),_sub(_hours),const SizedBox(height:8),_button('Edit working hours',_workingHours)]),TextButton(onPressed:_leavePage,child:const Text('Manage leave requests'))];
  }
  List<Widget> _patients() {
    final unique=<String,VetVisit>{}; for(final v in _visits) {unique.putIfAbsent('${v.pet}|${v.owner}',()=>v);}
    final q=_search.text.trim().toLowerCase(); final items=unique.values.where((v)=>'${v.pet} ${v.owner} ${v.species}'.toLowerCase().contains(q));
    return [_sub('Find your assigned demo patients.'),const SizedBox(height:12),TextField(controller:_search,onChanged:(_)=>setState((){}),decoration:_decoration('Search pet or owner',icon:Icons.search)),const SizedBox(height:16),if(items.isEmpty) _empty('No patients found.'),for(final v in items) _card([ListTile(contentPadding:EdgeInsets.zero,leading:_photo(v),title:Text(v.pet,style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('${v.species} · ${v.owner}'),trailing:const Icon(Icons.chevron_right),onTap:()=>_patient(v))]),];
  }
  List<Widget> _reports() {
    final items=_visits.where((v)=>(_filter=='All'||(_filter=='Final'?v.isFinal:!v.isFinal))&&(v.hasReport||v.isFinal));
    return [_sub('Review draft and final visit records.'),const SizedBox(height:12),_filters(['All','Draft','Final']),const SizedBox(height:12),if(items.isEmpty) _empty('No reports yet. Open an appointment to record an examination.'),for(final v in items) _visitTile(v)];
  }
  List<Widget> _profile()=>[_card([Row(children:[const CircleAvatar(radius:28,backgroundColor:_tint,child:Icon(Icons.medical_services_outlined,color:_rust)),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_title(_name.text),_sub(_specialty.text),_pill('DEMO',_rust)]))]),const Divider(height:28),_sub(_clinic.text),_sub('Sample license: ${_license.text}')]),const SizedBox(height:14),_card([_title('Workspace settings'),_action('Edit sample profile',Icons.edit_outlined,()=>setState(()=>_ready=false)),_action('Working hours',Icons.schedule,_workingHours),_action('Leave requests',Icons.event_busy,_leavePage),_action('Notifications',Icons.notifications_none,_notifications),_action('Switch account',Icons.swap_horiz,widget.onSwitch),_action('Sign out',Icons.logout,() async {await widget.onSignOut();})]),const SizedBox(height:14),_notice('Professional access is not verified. All clinical data stays on this device and is not encrypted. Never enter real patient or license information.')];
  Widget _action(String label,IconData icon,VoidCallback action)=>ListTile(contentPadding:EdgeInsets.zero,leading:Icon(icon,color:_rust),title:Text(label),trailing:const Icon(Icons.chevron_right),onTap:action);
  Widget _filters(List<String> labels)=>Wrap(spacing:8,runSpacing:6,children:[for(final s in labels) ChoiceChip(label:Text(s),selected:_filter==s,onSelected:(_)=>setState(()=>_filter=s),selectedColor:_tint,checkmarkColor:_rust)]);
  Widget _photo(VetVisit v)=>ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.asset('assets/owner_photos/${v.species=='Cat'?'cat':'dog'}.jpg',width:54,height:54,fit:BoxFit.cover,errorBuilder:(context,error,stackTrace)=>const SizedBox(width:54,height:54,child:Icon(Icons.pets,color:_rust))));
  Widget _visitTile(VetVisit v)=>_card([InkWell(onTap:()=>_visit(v),borderRadius:BorderRadius.circular(16),child:Row(children:[_photo(v),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${v.pet} · ${v.species}',style:const TextStyle(color:_ink,fontWeight:FontWeight.w800)),const SizedBox(height:4),Text(v.reason,style:const TextStyle(color:_muted,fontSize:12)),const SizedBox(height:4),Text('${v.time}  •  ${v.owner}',style:const TextStyle(color:_muted,fontSize:11)),const SizedBox(height:6),_pill(v.status,v.isFinal?_green:_rust)])),const Icon(Icons.chevron_right,color:_muted)]))]);
  Future<void> _patient(VetVisit v) async {await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>_detailPage('Patient record',[_card([Row(children:[_photo(v),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_title(v.pet),_sub('${v.species} · ${v.owner}'),_pill('Sample patient',_rust)]))])]),const SizedBox(height:16),_title('Medical history'),_sub('Records from demo visits only.'),const SizedBox(height:10),for(final visit in _visits.where((x)=>x.pet==v.pet&&x.owner==v.owner)) _card([ListTile(contentPadding:EdgeInsets.zero,title:Text(visit.reason),subtitle:Text('${visit.date} · ${visit.status}'),trailing:const Icon(Icons.chevron_right),onTap:()=>_visit(visit))])])));if(mounted)setState((){});}
  Future<void> _visit(VetVisit v) async {
    final updated=await Navigator.of(context).push<VetVisit>(MaterialPageRoute(builder:(_)=>_VisitEditor(visit:v)));
    if(!mounted||updated==null)return;
    final i=_visits.indexWhere((x)=>x.id==updated.id); if(i<0)return;
    final original=_visits[i];setState(()=>_visits[i]=updated);
    if(!await _save()){if(mounted)setState(()=>_visits[i]=original);}else if(mounted){_message(updated.isFinal?'Final report saved locally.':'Visit saved locally.');}
  }
  Future<void> _workingHours() async {
    final days=List<String>.of(_days);final hours=TextEditingController(text:_hours);
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:const Text('Working hours'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[Wrap(spacing:5,children:[for(final d in ['Sun','Mon','Tue','Wed','Thu','Fri','Sat']) FilterChip(label:Text(d),selected:days.contains(d),onSelected:(b)=>refresh(() { if (b) { days.add(d); } else { days.remove(d); } }))]),_field('Working hours',hours)])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))])));
    final value=hours.text.trim();hours.dispose();if(!mounted||ok!=true)return;if(days.isEmpty||value.isEmpty){_message('Choose days and enter working hours.');return;}final prevDays=_days,prevHours=_hours;setState((){_days=days;_hours=value;});if(!await _save()&&mounted)setState((){_days=prevDays;_hours=prevHours;});
  }
  Future<void> _leavePage() async {
    final date=await showDatePicker(context:context,initialDate:DateTime.now(),firstDate:DateTime.now(),lastDate:DateTime.now().add(const Duration(days:365)),helpText:'Choose a demo leave date');
    if(!mounted)return;
    if(date!=null){final reason=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Request demo leave'),content:_field('Reason',reason),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Submit'))]));final text=reason.text.trim();reason.dispose();if(!mounted)return;if(ok==true&&text.isNotEmpty){final entry=<String,dynamic>{'date':vetDate(date),'reason':text,'status':'Pending (demo)'};setState(()=>_leave.add(entry));if(!await _save()&&mounted)setState(()=>_leave.remove(entry));}}
    if(!mounted)return;await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>_detailPage('Leave requests',[_notice('Local preview. No request is sent to the clinic.'),const SizedBox(height:12),if(_leave.isEmpty)_empty('No leave requests.'),for(final l in _leave)_card([_title(l['date'].toString()),_sub(l['reason'].toString()),_pill(l['status'].toString(),_rust)])])));
  }
  Future<void> _notifications() async {setState(()=>_notificationsRead=true);await _save();if(!mounted)return;await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>_detailPage('Notifications',[_notice('Sample notifications · no push delivery'),const SizedBox(height:12),_card([_title('Today’s schedule'),_sub('${_today.length} visits are assigned in this demo.')]),_card([_title('Workspace reminder'),_sub('Review draft reports before completing a visit.')])])));}
}

class _VisitEditor extends StatefulWidget {
  const _VisitEditor({required this.visit});final VetVisit visit;
  @override State<_VisitEditor> createState()=>_VisitEditorState();
}
class _VisitEditorState extends State<_VisitEditor>{
  late final VetVisit v=VetVisit.fromJson(widget.visit.toJson());
  late final Map<String,TextEditingController> c={for(final e in {'Symptoms':v.symptoms,'Weight (kg)':v.weight,'Temperature (°C)':v.temperature,'Diagnosis':v.diagnosis,'Treatment plan':v.treatment,'Prescription / dose / frequency':v.medication,'Vaccination record':v.vaccination,'Follow-up notes':v.followUp}.entries)e.key:TextEditingController(text:e.value)};
  @override void dispose(){for(final x in c.values){x.dispose();}super.dispose();}
  void _save(bool finalise){
    if(finalise&&(c['Diagnosis']!.text.trim().isEmpty||c['Treatment plan']!.text.trim().isEmpty)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter diagnosis and treatment plan before finalizing.')));return;}
    String val(String k)=>c[k]!.text.trim();v.symptoms=val('Symptoms');v.weight=val('Weight (kg)');v.temperature=val('Temperature (°C)');v.diagnosis=val('Diagnosis');v.treatment=val('Treatment plan');v.medication=val('Prescription / dose / frequency');v.vaccination=val('Vaccination record');v.followUp=val('Follow-up notes');v.status=finalise?'Completed':'In progress';Navigator.pop(context,v);
  }
  Future<void> _confirm() async {final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Finalize demo visit?'),content:const Text('The local report will become read-only. Nothing is sent to the owner or clinic.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Finalize'))]));if(mounted&&yes==true)_save(true);}
  @override Widget build(BuildContext context)=>_detailPage(v.isFinal?'Visit summary':'Examination',[
    _notice('Fictional patient · local preview only'),const SizedBox(height:12),_card([_title('${v.pet} · ${v.species}',size:24),_sub('Owner: ${v.owner}'),_sub('${v.date} · ${v.time}'),_sub(v.reason),_pill(v.status,v.isFinal?_green:_rust)]),const SizedBox(height:12),if(!v.isFinal&&v.status=='Scheduled') _button('Start examination',()=>setState(()=>v.status='In progress')),const SizedBox(height:12),
    for(final section in {'Clinical findings':['Symptoms','Weight (kg)','Temperature (°C)'],'Diagnosis & care':['Diagnosis','Treatment plan'],'Prescription & vaccination':['Prescription / dose / frequency','Vaccination record'],'Follow-up':['Follow-up notes']}.entries) _card([_title(section.key),const SizedBox(height:10),for(final k in section.value)_field(k,c[k]!,lines:k=='Weight (kg)'||k=='Temperature (°C)'?1:3,readOnly:v.isFinal)]),
    if(!v.isFinal) ...[const SizedBox(height:8),_button('Save draft',()=>_save(false)),const SizedBox(height:10),OutlinedButton(onPressed:_confirm,child:const Text('Finalize visit'))],if(v.isFinal)_notice('Final local report · read only')]);
}
Widget _detailPage(String name,List<Widget> children)=>Scaffold(backgroundColor:_paper,appBar:AppBar(backgroundColor:_paper,foregroundColor:_ink,title:Text(name,style:const TextStyle(fontWeight:FontWeight.w800))),body:SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(20,12,20,32),children:children)));
Widget _title(String text,{double size=18})=>Text(text,style:TextStyle(color:_ink,fontSize:size,fontWeight:FontWeight.w800,height:1.2));
Widget _sub(String text)=>Padding(padding:const EdgeInsets.only(top:5),child:Text(text,style:const TextStyle(color:_muted,fontSize:13,height:1.5)));
Widget _card(List<Widget> children)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20),border:Border.all(color:_line)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:children));
Widget _pill(String text,Color color)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),decoration:BoxDecoration(color:color.withAlpha(20),borderRadius:BorderRadius.circular(20)),child:Text(text,style:TextStyle(color:color,fontSize:10,fontWeight:FontWeight.w700)));
Widget _notice(String text)=>Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:_tint,borderRadius:BorderRadius.circular(14)),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.info_outline,color:_rust,size:19),const SizedBox(width:8),Expanded(child:Text(text,style:const TextStyle(color:_ink,fontSize:12,height:1.4)))]));
Widget _metric(String label,int value,IconData icon)=>_card([Icon(icon,color:_rust,size:21),const SizedBox(height:10),_title('$value',size:26),_sub(label)]);
Widget _empty(String text)=>_card([const Icon(Icons.inbox_outlined,color:_muted,size:32),_sub(text)]);
Widget _button(String text,VoidCallback? action)=>FilledButton(onPressed:action,style:FilledButton.styleFrom(backgroundColor:_rust,foregroundColor:Colors.white,minimumSize:const Size(double.infinity,52),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),child:Text(text,style:const TextStyle(fontWeight:FontWeight.w700)));
InputDecoration _decoration(String label,{IconData? icon})=>InputDecoration(labelText:label,prefixIcon:icon==null?null:Icon(icon,color:_muted),filled:true,fillColor:_paper,border:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:_line)),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:_line)),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(13),borderSide:const BorderSide(color:_rust)));
Widget _field(String label,TextEditingController c,{int lines=1,bool readOnly=false})=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:c,readOnly:readOnly,maxLines:lines,keyboardType:lines>1?TextInputType.multiline:TextInputType.text,textInputAction:lines>1?TextInputAction.newline:TextInputAction.next,decoration:_decoration(label)));
