import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Fictional store data, isolated by account. Never grants a server role.
class StoreDemoRepository {
  StoreDemoRepository(this.accountId);
  final String accountId;
  String get _key => 'petcare.store.demo.v1.$accountId';
  Future<StoreDemoData> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    return raw == null ? StoreDemoData.sample() : StoreDemoData.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }
  Future<void> save(StoreDemoData data) async {
    if (!await (await SharedPreferences.getInstance()).setString(_key, jsonEncode(data.toJson()))) {
      throw StateError('Local save failed');
    }
  }
}
class StoreProduct {
  StoreProduct(this.id, this.name, this.category, this.price, this.stock, {this.active = true});
  final String id, name, category;
  final double price;
  final int stock;
  final bool active;
  StoreProduct withStock(int value) => StoreProduct(id, name, category, price, value, active: active);
  Map<String, dynamic> toJson() => {'id':id,'name':name,'category':category,'price':price,'stock':stock,'active':active};
  factory StoreProduct.fromJson(Map<String,dynamic> j) => StoreProduct(j['id'] as String,j['name'] as String,j['category'] as String,(j['price'] as num).toDouble(),j['stock'] as int,active:j['active'] as bool? ?? true);
}
class StoreOrder {
  StoreOrder(this.id,this.customer,this.item,this.total,this.mode,this.status);
  final String id,customer,item,mode,status;
  final double total;
  String? get next => switch(status) {
    'New' => 'Accepted', 'Accepted' => 'Preparing', 'Preparing' => mode == 'Pickup' ? 'Ready for pickup' : 'Out for delivery', 'Ready for pickup' || 'Out for delivery' => 'Completed', _ => null,
  };
  bool get canCancel => status == 'New' || status == 'Accepted' || status == 'Preparing';
  StoreOrder withStatus(String value) {
    if (value != next && !(value == 'Cancelled' && canCancel)) throw StateError('Invalid order transition');
    return StoreOrder(id,customer,item,total,mode,value);
  }
  Map<String,dynamic> toJson()=>{'id':id,'customer':customer,'item':item,'total':total,'mode':mode,'status':status};
  factory StoreOrder.fromJson(Map<String,dynamic> j)=>StoreOrder(j['id'] as String,j['customer'] as String,j['item'] as String,(j['total'] as num).toDouble(),j['mode'] as String,j['status'] as String);
}
class StoreDemoData {
  StoreDemoData({required this.profile,required this.products,required this.orders,required this.categories,required this.areas,required this.offers,this.ready=false,this.pickup=true,this.delivery=true});
  Map<String,String> profile;
  List<StoreProduct> products;
  List<StoreOrder> orders;
  List<String> categories;
  Map<String,double> areas;
  List<Map<String,dynamic>> offers;
  bool ready,pickup,delivery;
  double get revenue => orders.where((o)=>o.status=='Completed').fold(0.0,(sum,o)=>sum+o.total);
  factory StoreDemoData.sample()=>StoreDemoData(profile:{'Store name':'Happy Paws Shop','Governorate':'Cairo','Address':'Sample street, building 12','Business phone':'01000000000','Business email':'shop@example.com','Manager name':'Alex','Opening hours':'09:00 - 21:00','About':'Sample pet supplies store'},products:[StoreProduct('p1','Dry cat food','Food',280,18),StoreProduct('p2','Dog leash','Accessories',150,4),StoreProduct('p3','Cat litter','Care',190,0)],orders:[StoreOrder('PC-101','Sample customer A','Dry cat food × 2',560,'Delivery','New'),StoreOrder('PC-102','Sample customer B','Dog leash × 1',150,'Pickup','Preparing'),StoreOrder('PC-103','Sample customer A','Cat litter × 1',190,'Delivery','Completed')],categories:['Food','Accessories','Care','Toys'],areas:{'Cairo':45,'Giza':55},offers:[{'name':'Welcome offer','percent':10,'active':true}]);
  Map<String,dynamic> toJson()=>{'profile':profile,'products':products.map((p)=>p.toJson()).toList(),'orders':orders.map((o)=>o.toJson()).toList(),'categories':categories,'areas':areas,'offers':offers,'ready':ready,'pickup':pickup,'delivery':delivery};
  factory StoreDemoData.fromJson(Map<String,dynamic> j)=>StoreDemoData(profile:Map<String,String>.from(j['profile'] as Map),products:(j['products'] as List).map((v)=>StoreProduct.fromJson(Map<String,dynamic>.from(v as Map))).toList(),orders:(j['orders'] as List).map((v)=>StoreOrder.fromJson(Map<String,dynamic>.from(v as Map))).toList(),categories:List<String>.from(j['categories'] as List),areas:(j['areas'] as Map).map((k,v)=>MapEntry(k as String,(v as num).toDouble())),offers:(j['offers'] as List).map((v)=>Map<String,dynamic>.from(v as Map)).toList(),ready:j['ready']==true,pickup:j['pickup']==true,delivery:j['delivery']==true);
  StoreDemoData copy()=>StoreDemoData.fromJson(Map<String,dynamic>.from(jsonDecode(jsonEncode(toJson())) as Map));
}
