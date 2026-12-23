import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare/features/admin/admin_demo_repository.dart';
import 'package:petcare/features/admin/admin_workspace.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('decisions require reasons and allowed transitions',(){final d=AdminDemoData.sample();expect(()=>d.transition('C-101','Approved',''),throwsStateError);d.transition('C-101','Approved','Sample documents reviewed');expect(d.pending,3);expect(d.audit.length,1);expect(()=>d.transition('C-101','Rejected','test'),throwsStateError);});
  test('commission excludes adoption and unfinished orders',(){final d=AdminDemoData.sample();expect(d.completedVolume,910);expect(d.commission,45.5);d.updateRate(10);expect(d.commission,91);expect(()=>d.updateRate(-1),throwsStateError);});
  test('local decisions persist',()async{final repo=AdminDemoRepository();final d=await repo.load();d.transition('U-101','Suspended','Sample reason');await repo.save(d);final loaded=await repo.load();expect(loaded.items.firstWhere((x)=>x.id=='U-101').status,'Suspended');expect(loaded.audit.length,1);});
  testWidgets('opens demo and navigates to verification',(tester)async{await tester.binding.setSurfaceSize(const Size(430,900));addTearDown(()=>tester.binding.setSurfaceSize(null));bool exited=false;await tester.pumpWidget(MaterialApp(home:AdminWorkspace(onExit:()=>exited=true)));await tester.pumpAndSettle();expect(find.text('Overview'),findsOneWidget);await tester.tap(find.byKey(const Key('admin_tab_1')));await tester.pumpAndSettle();expect(find.text('Verification'),findsOneWidget);expect(find.text('Happy Paws Clinic'),findsOneWidget);await tester.tap(find.byTooltip('Exit admin demo'));expect(exited,isTrue);expect(tester.takeException(),isNull);});
}
