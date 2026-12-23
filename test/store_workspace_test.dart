import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare/features/owner/owner_session.dart';
import 'package:petcare/features/store_manager/store_demo_repository.dart';
import 'package:petcare/features/store_manager/store_workspace.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('sample order transitions and final sales',(){final d=StoreDemoData.sample();final o=d.orders.first;expect(o.next,'Accepted');expect(()=>o.withStatus('Completed'),throwsStateError);final done=o.withStatus('Accepted').withStatus('Preparing').withStatus('Out for delivery').withStatus('Completed');expect(done.next,isNull);d.orders[0]=done;expect(d.revenue,750);expect(d.orders[1].next,'Ready for pickup');});
  test('store data is isolated and persisted',() async {final a=StoreDemoRepository('a'),b=StoreDemoRepository('b');final d=await a.load();d.ready=true;d.products[0]=d.products[0].withStock(42);await a.save(d);expect((await a.load()).products[0].stock,42);expect((await b.load()).ready,isFalse);});
  testWidgets('opens registered store and navigates', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430,900));addTearDown(()=>tester.binding.setSurfaceSize(null));
    final repo=StoreDemoRepository('store-test');final d=await repo.load();d.ready=true;await repo.save(d);
    bool switched=false;
    await tester.pumpWidget(MaterialApp(home:StoreManagerWorkspace(session:OwnerSession(id:'store-test',requestedAccountType:'STORE_MANAGER'),onSwitch:()=>switched=true,onSignOut:()async{})));
    await tester.pumpAndSettle();expect(find.text('Overview'),findsOneWidget);
    await tester.tap(find.byKey(const Key('store_tab_1')));await tester.pumpAndSettle();expect(find.text('Add product'),findsOneWidget);
    await tester.tap(find.byTooltip('Switch account'));expect(switched,isTrue);expect(tester.takeException(),isNull);
  });
}
