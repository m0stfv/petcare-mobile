import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Entirely fictional, device-local data. Never grants a server role.
class AdminDemoItem {
  const AdminDemoItem(this.id, this.kind, this.title, this.detail, this.status, {this.amount = 0});
  final String id, kind, title, detail, status;
  final double amount;
  AdminDemoItem withStatus(String next) => AdminDemoItem(id, kind, title, detail, next, amount: amount);
  Map<String, dynamic> toJson() => {'id':id,'kind':kind,'title':title,'detail':detail,'status':status,'amount':amount};
  factory AdminDemoItem.fromJson(Map<String,dynamic> j) => AdminDemoItem(j['id'] as String,j['kind'] as String,j['title'] as String,j['detail'] as String,j['status'] as String,amount:(j['amount'] as num).toDouble());
  List<String> get actions => switch(kind) {
    'Clinic' || 'Store' || 'Doctor' || 'Adoption' => status == 'Pending' ? ['Approved','Rejected'] : [],
    'User' => status == 'Active' ? ['Suspended'] : status == 'Suspended' ? ['Active'] : [],
    'Complaint' => status == 'Open' ? ['In review','Resolved'] : status == 'In review' ? ['Resolved'] : [],
    _ => [],
  };
}
class AdminDemoData {
  AdminDemoData(this.items,this.audit,this.rate);
  final List<AdminDemoItem> items;
  final List<String> audit;
  double rate;
  factory AdminDemoData.sample() => AdminDemoData([
    const AdminDemoItem('C-101','Clinic','Happy Paws Clinic','Cairo · Sample clinic license and manager ID','Pending'),
    const AdminDemoItem('C-102','Clinic','City Vet Center','Giza · Sample approved provider','Approved'),
    const AdminDemoItem('S-101','Store','Pet Corner','Cairo · Sample business registration','Pending'),
    const AdminDemoItem('D-101','Doctor','Dr. Alex','Sample veterinary credential · Happy Paws','Pending'),
    const AdminDemoItem('A-101','Adoption','Luna · Cat','Sample adoption listing · No commission','Pending'),
    const AdminDemoItem('U-101','User','Sample owner A','Pet Owner · owner@example.com','Active'),
    const AdminDemoItem('U-102','User','Sample manager B','Clinic Manager · manager@example.com','Active'),
    const AdminDemoItem('U-103','User','Sample store C','Store Manager · shop@example.com','Suspended'),
    const AdminDemoItem('B-101','Booking','Routine check-up','Sample owner A · City Vet Center','Completed',amount:350),
    const AdminDemoItem('B-102','Booking','Vaccination visit','Sample owner B · City Vet Center','Confirmed',amount:200),
    const AdminDemoItem('O-101','Order','Pet food order','Pet Corner · Delivery','Completed',amount:560),
    const AdminDemoItem('O-102','Order','Leash order','Pet Corner · Pickup','Preparing',amount:150),
    const AdminDemoItem('R-101','Complaint','Delivery delay','Sample complaint about an order','Open'),
    const AdminDemoItem('R-102','Complaint','Appointment question','Sample support request','In review'),
  ],[],5);
  double get completedVolume => items.where((x)=>(x.kind=='Booking'||x.kind=='Order')&&x.status=='Completed').fold(0.0,(sum,x)=>sum+x.amount);
  double get commission => completedVolume*rate/100;
  int get pending => items.where((x)=>x.status=='Pending').length;
  void transition(String id,String next,String reason) {
    final index=items.indexWhere((x)=>x.id==id);
    if(index<0)throw StateError('Unknown item');
    final item=items[index];
    if(!item.actions.contains(next)||reason.trim().isEmpty)throw StateError('Invalid decision or missing reason');
    items[index]=item.withStatus(next);
    audit.insert(0,'${item.id} · ${item.status} → $next · ${reason.trim()}');
  }
  void updateRate(double value) {
    if(!value.isFinite||value<0||value>100)throw StateError('Invalid rate');
    rate=value; audit.insert(0,'Sample commission rate changed to $value%');
  }
  Map<String,dynamic> toJson()=>{'items':items.map((x)=>x.toJson()).toList(),'audit':audit,'rate':rate};
  factory AdminDemoData.fromJson(Map<String,dynamic> j)=>AdminDemoData((j['items'] as List).map((x)=>AdminDemoItem.fromJson(Map<String,dynamic>.from(x as Map))).toList(),List<String>.from(j['audit'] as List),(j['rate'] as num).toDouble());
  AdminDemoData copy()=>AdminDemoData.fromJson(Map<String,dynamic>.from(jsonDecode(jsonEncode(toJson())) as Map));
}
class AdminDemoRepository {
  static const key='petcare.admin.local.demo.v1';
  Future<AdminDemoData> load() async {
    final raw=(await SharedPreferences.getInstance()).getString(key);
    return raw==null?AdminDemoData.sample():AdminDemoData.fromJson(Map<String,dynamic>.from(jsonDecode(raw) as Map));
  }
  Future<void> save(AdminDemoData data) async {
    if(!await (await SharedPreferences.getInstance()).setString(key,jsonEncode(data.toJson())))throw StateError('Local save failed');
  }
}
