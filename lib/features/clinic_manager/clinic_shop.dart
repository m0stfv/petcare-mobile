part of 'clinic_operations.dart';

/// Local retail catalogue. Clinical inventory and medical prescriptions are
/// intentionally separate; no prescription medicine or vaccine sales here.
class ClinicShop {
  static const categories = [
    'Food',
    'Care',
    'Accessories',
    'Hygiene',
    'Other supplies',
  ];
  static const products = 'shopProducts';
  static const orders = 'shopOrders';
  static const lines = 'shopOrderLines';

  static void saveProduct(ClinicBranch branch, ClinicRow values, {String? id}) {
    final name = ClinicData.requiredText(values, 'name', 'product name');
    final category = values['category'];
    if (!categories.contains(category)) {
      throw const FormatException('Choose a product category.');
    }
    final price = ClinicData.number(values['price'], 'Price', min: 1);
    final stock = ClinicData.number(values['stock'], 'Available stock');
    if (branch
        .rows(products)
        .any(
          (r) =>
              r['id'] != id && r['name']!.toLowerCase() == name.toLowerCase(),
        )) {
      throw StateError('A product with this name already exists.');
    }
    final row = <String, String>{
      'name': name,
      'category': category!,
      'description': values['description']?.trim() ?? '',
      'price': '$price',
      'stock': '$stock',
      'photo': values['photo'] ?? '',
      'status': values['status'] == 'Active' ? 'Active' : 'Hidden',
    };
    if (id == null) {
      branch.add(products, row);
    } else {
      branch.find(products, id).addAll(row);
    }
    branch.log('Shop product saved: $name');
  }

  static ClinicRow placeOrder(
    ClinicBranch branch, {
    required String ownerId,
    required String name,
    required String phone,
    required Map<String, int> cart,
    required String method,
    String address = '',
  }) {
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    if (ownerId.isEmpty ||
        name.trim().isEmpty ||
        cleanPhone.length < 7 ||
        cleanPhone.length > 15) {
      throw const FormatException(
        'Complete your owner profile with a valid name and phone.',
      );
    }
    if (cart.isEmpty) {
      throw StateError('Your cart is empty.');
    }
    if (!['Pickup', 'Delivery'].contains(method)) {
      throw const FormatException('Choose a fulfillment method.');
    }
    if (method == 'Delivery' &&
        (branch.profile['shopDelivery'] != 'yes' ||
            address.trim().length < 10)) {
      throw StateError('Delivery is unavailable or the address is incomplete.');
    }
    final fee = method == 'Delivery'
        ? ClinicData.number(branch.profile['shopFee'], 'Delivery fee')
        : 0;
    final snapshots = <ClinicRow>[];
    var subtotal = 0;
    for (final item in cart.entries) {
      final product = branch.find(products, item.key);
      final price = ClinicData.number(product['price'], 'Price', min: 1);
      if (product['status'] != 'Active' ||
          item.value < 1 ||
          item.value > ClinicData.amount(product, 'stock')) {
        throw StateError(
          'Insufficient stock or unavailable product: ${product['name']}.',
        );
      }
      subtotal += price * item.value;
      snapshots.add({
        'productId': item.key,
        'name': product['name']!,
        'price': '$price',
        'quantity': '${item.value}',
      });
    }
    final order = branch.add(orders, {
      'ownerId': ownerId,
      'name': name.trim(),
      'phone': cleanPhone,
      'method': method,
      'address': method == 'Delivery' ? address.trim() : '',
      'subtotal': '$subtotal',
      'fee': '$fee',
      'total': '${subtotal + fee}',
      'status': 'Pending',
      'date': DateTime.now().toIso8601String(),
      'payment': 'Unpaid',
    });
    for (final line in snapshots) {
      final product = branch.find(products, line['productId']!);
      product['stock'] =
          '${ClinicData.amount(product, 'stock') - ClinicData.amount(line, 'quantity')}';
      branch.add(lines, {...line, 'orderId': order['id']!});
    }
    branch.log('New clinic shop order');
    return order;
  }

  static List<ClinicRow> orderLines(ClinicBranch branch, String id) =>
      branch.rows(lines).where((r) => r['orderId'] == id).toList();

  static List<String> nextStatuses(ClinicRow order, {required bool manager}) {
    final status = order['status'];
    if (!manager) {
      return status == 'Pending' ? ['Cancelled'] : [];
    }
    return switch (status) {
      'Pending' => ['Confirmed', 'Cancelled'],
      'Confirmed' => [
        order['method'] == 'Pickup' ? 'Ready for pickup' : 'Out for delivery',
        'Cancelled',
      ],
      'Ready for pickup' || 'Out for delivery' => ['Completed', 'Cancelled'],
      _ => [],
    };
  }

  static void transition(
    ClinicBranch branch,
    String id,
    String next, {
    required bool manager,
    String ownerId = '',
  }) {
    final order = branch.find(orders, id);
    if ((!manager && (ownerId.isEmpty || order['ownerId'] != ownerId)) ||
        !nextStatuses(order, manager: manager).contains(next)) {
      throw StateError('This order change is not allowed.');
    }
    if (next == 'Cancelled') {
      for (final line in orderLines(branch, id)) {
        final product = branch.find(products, line['productId']!);
        product['stock'] =
            '${ClinicData.amount(product, 'stock') + ClinicData.amount(line, 'quantity')}';
      }
    }
    order['status'] = next;
    if (next == 'Completed') {
      order['payment'] = 'Cash collected';
      order['completedAt'] = DateTime.now().toIso8601String();
    }
    branch.log('Shop order $next');
  }
}

extension _ManagerShop on _ClinicOperationsState {
  Future<void> _openShop({bool orders = false}) async {
    if (!_manager || !_hasBranch || _busy) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ClinicShopPage(branchId: _branchId!, manager: true, initialOrders: orders),
      ),
    );
    if (mounted) await _load();
  }
}

extension _OwnerShop on _ClinicOwnerPortalState {
  Future<void> _openShop(String branchId) async {
    if (_busy) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            ClinicShopPage(branchId: branchId, session: widget.session),
      ),
    );
    if (mounted) await _load();
  }
}

class ClinicShopPage extends StatefulWidget {
  const ClinicShopPage({
    super.key,
    required this.branchId,
    this.manager = false,
    this.initialOrders = false,
    this.session,
  });
  final String branchId;
  final bool manager, initialOrders;
  final OwnerSession? session;
  @override
  State<ClinicShopPage> createState() => _ClinicShopPageState();
}

class _ClinicShopPageState extends State<ClinicShopPage> {
  ClinicData? _data;
  bool _busy = true;
  String _error = '',
      _tab = 'Products',
      _query = '',
      _category = 'All',
      _method = 'Pickup';
  String _orderFilter = 'All', _orderQuery = '';
  final _cart = <String, int>{};
  final _address = TextEditingController();
  ClinicBranch? get _branch => _data?.branches[widget.branchId];
  String get _ownerId => widget.session?.id ?? '';
  int get _count => _cart.values.fold(0, (sum, n) => sum + n);
  @override
  void initState() {
    super.initState();
    if (widget.manager && widget.initialOrders) _tab = 'Orders';
    _load();
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final data = await ClinicData.load();
      if (mounted) {
        setState(() {
          _data = data;
          _error = data.branches.containsKey(widget.branchId)
              ? ''
              : 'Clinic is unavailable.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _commit(void Function(ClinicBranch) action) async {
    if (_busy) throw StateError('Please wait.');
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final data = await ClinicData.load();
      final branch = data.branches[widget.branchId];
      if (branch == null) throw StateError('Clinic is unavailable.');
      action(branch);
      await data.save();
      if (mounted) setState(() => _data = data);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _act(
    void Function(ClinicBranch) action, {
    VoidCallback? done,
  }) async {
    try {
      await _commit(action);
      if (mounted) done?.call();
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    }
  }

  void _switch(String tab) => setState(() {
    _tab = tab;
    _error = '';
  });
  Widget _card(List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: _line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
  Widget _heading(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 23,
      fontWeight: FontWeight.w800,
      color: _ink,
    ),
  );
  Widget _note(String text) => Text(
    text,
    style: const TextStyle(color: _muted, fontSize: 13, height: 1.4),
  );
  Widget _button(String text, VoidCallback action, {bool outline = false}) =>
      outline
      ? OutlinedButton(onPressed: _busy ? null : action, child: Text(text))
      : FilledButton(onPressed: _busy ? null : action, child: Text(text));
  Future<void> _edit([ClinicRow? product]) async {
    if (!widget.manager) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ShopProductForm(
          initial: product ?? const {},
          save: (v) =>
              _commit((b) => ClinicShop.saveProduct(b, v, id: product?['id'])),
        ),
      ),
    );
  }

  void _quantity(ClinicRow row, int change) {
    final id = row['id']!;
    final count = (_cart[id] ?? 0) + change;
    if (change > 0 && count > ClinicData.amount(row, 'stock')) return;
    setState(() {
      if (count <= 0) {
        _cart.remove(id);
      } else {
        _cart[id] = count;
      }
    });
  }

  List<Widget> _products(ClinicBranch branch) {
    final rows = branch
        .rows(ClinicShop.products)
        .where(
          (r) =>
              (widget.manager || r['status'] == 'Active') &&
              (_category == 'All' || r['category'] == _category) &&
              '${r['name']} ${r['description']}'.toLowerCase().contains(
                _query.toLowerCase(),
              ),
        )
        .toList();
    return [
      if (widget.manager) ...[
        _card([
          _heading('Retail overview'),
          Text(
            '${branch.rows(ClinicShop.products).length} products · ${branch.rows(ClinicShop.orders).where((r) => r['status'] == 'Pending').length} pending orders',
          ),
          Text(
            'Cash collected: EGP ${branch.rows(ClinicShop.orders).where((r) => r['status'] == 'Completed').fold(0, (sum, r) => sum + ClinicData.amount(r, 'total'))}',
          ),
          _button('Add product', () => _edit()),
        ]),
      ],
      TextField(
        onChanged: (v) => setState(() => _query = v),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Search products',
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final c in ['All', ...ClinicShop.categories])
            ChoiceChip(
              label: Text(c),
              selected: _category == c,
              onSelected: _busy ? null : (_) => setState(() => _category = c),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (rows.isEmpty)
        _card([
          _heading('No products found'),
          _note(
            widget.manager
                ? 'Add retail products to your clinic shop.'
                : 'Try another category or check back later.',
          ),
        ]),
      for (final r in rows)
        _card([
          _shopPhoto(r['photo'] ?? '', height: 150),
          const SizedBox(height: 10),
          Text(
            r['name']!,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          _note(
            '${r['category']} · ${r['stock']} available${widget.manager ? ' · ${r['status']}' : ''}',
          ),
          if ((r['description'] ?? '').isNotEmpty) Text(r['description']!),
          Text(
            'EGP ${r['price']}',
            style: const TextStyle(
              fontSize: 19,
              color: _rust,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (widget.manager)
            _button('Edit product', () => _edit(r), outline: true)
          else
            FilledButton(
              onPressed:
                  _busy ||
                      _ownerId.isEmpty ||
                      (_cart[r['id']] ?? 0) >= ClinicData.amount(r, 'stock')
                  ? null
                  : () => _quantity(r, 1),
              child: Text(
                ClinicData.amount(r, 'stock') == 0
                    ? 'Out of stock'
                    : 'Add to cart (${_cart[r['id']] ?? 0})',
              ),
            ),
        ]),
    ];
  }

  List<Widget> _checkout(ClinicBranch branch) {
    final rows = branch
        .rows(ClinicShop.products)
        .where((r) => _cart.containsKey(r['id']))
        .toList();
    final subtotal = rows.fold(
      0,
      (sum, r) => sum + ClinicData.amount(r, 'price') * _cart[r['id']]!,
    );
    final delivery = branch.profile['shopDelivery'] == 'yes';
    final method = delivery ? _method : 'Pickup';
    final fee = method == 'Delivery'
        ? ClinicData.amount(branch.profile, 'shopFee')
        : 0;
    final valid =
        rows.length == _cart.length &&
        rows.every(
          (r) =>
              r['status'] == 'Active' &&
              _cart[r['id']]! <= ClinicData.amount(r, 'stock'),
        );
    return [
      _heading('Your cart'),
      if (_cart.isEmpty)
        _card([
          _note('Your cart is empty.'),
          _button('Browse products', () => _switch('Products')),
        ])
      else ...[
        for (final r in rows)
          _card([
            Text(
              r['name']!,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            _note('EGP ${r['price']} each'),
            Row(
              children: [
                IconButton(
                  tooltip: 'Decrease ${r['name']}',
                  onPressed: _busy ? null : () => _quantity(r, -1),
                  icon: const Icon(Icons.remove),
                ),
                Text('${_cart[r['id']]}'),
                IconButton(
                  tooltip: 'Increase ${r['name']}',
                  onPressed:
                      _busy || _cart[r['id']]! >= ClinicData.amount(r, 'stock')
                      ? null
                      : () => _quantity(r, 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ]),
        if (!valid)
          _card([
            const Text(
              'Some products are no longer available in the requested quantity.',
            ),
            _button('Clear cart', () => setState(_cart.clear), outline: true),
          ]),
        _card([
          const Text(
            'Fulfillment',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Clinic pickup'),
                selected: method == 'Pickup',
                onSelected: _busy
                    ? null
                    : (_) => setState(() => _method = 'Pickup'),
              ),
              if (delivery)
                ChoiceChip(
                  label: const Text('Home delivery'),
                  selected: method == 'Delivery',
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _method = 'Delivery'),
                ),
            ],
          ),
          if (method == 'Delivery')
            TextField(
              controller: _address,
              enabled: !_busy,
              maxLines: 2,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Full delivery address',
              ),
            ),
          _note('Cash on pickup or delivery. No online payment.'),
          const Divider(),
          Text('Subtotal: EGP $subtotal'),
          Text('Delivery: EGP $fee'),
          Text(
            'Total: EGP ${subtotal + fee}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          _note(
            'Your name, phone and delivery address (if applicable) will be shared with this clinic.',
          ),
          FilledButton(
            onPressed:
                _busy ||
                    !valid ||
                    (method == 'Delivery' && _address.text.trim().length < 10)
                ? null
                : () => _act(
                    (b) => ClinicShop.placeOrder(
                      b,
                      ownerId: _ownerId,
                      name: widget.session?.name ?? '',
                      phone: widget.session?.phone ?? '',
                      cart: Map.of(_cart),
                      method: method,
                      address: _address.text,
                    ),
                    done: () => setState(() {
                      _cart.clear();
                      _address.clear();
                      _tab = 'Orders';
                    }),
                  ),
            child: const Text('Place cash order'),
          ),
        ]),
      ],
    ];
  }

  List<Widget> _orders(ClinicBranch branch) {
    final rows = branch
        .rows(ClinicShop.orders)
        .where(
          (r) =>
              widget.manager ||
              (_ownerId.isNotEmpty && r['ownerId'] == _ownerId),
        )
        .where((r) => !widget.manager || ((_orderFilter == 'All' || r['status'] == _orderFilter) && r.values.any((v) => v.toLowerCase().contains(_orderQuery.toLowerCase()))))
        .toList()
        .reversed;
    return [
      _heading(widget.manager ? 'Shop orders' : 'My clinic orders'),
      if (widget.manager) ...[
        TextField(onChanged: (v) => setState(() => _orderQuery = v), decoration: const InputDecoration(hintText: 'Search order or customer')),
        Wrap(spacing: 6, children: [for (final status in ['All', ...branch.rows(ClinicShop.orders).map((r) => r['status']!).toSet()]) ChoiceChip(label: Text(status), selected: _orderFilter == status, onSelected: (_) => setState(() => _orderFilter = status))]),
      ],
      if (rows.isEmpty) _card([_note('No orders yet.')]),
      for (final r in rows)
        _card([
          Text(
            '${r['status']} · EGP ${r['total']}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 17,
              color: _rust,
            ),
          ),
          _note(
            '${r['method']} · ${r['payment']} · ${r['date']?.split('T').first}',
          ),
          if (widget.manager) Text('${r['name']} · ${r['phone']}'),
          if ((r['address'] ?? '').isNotEmpty) Text(r['address']!),
          for (final line in ClinicShop.orderLines(branch, r['id']!))
            Text(
              '${line['name']} × ${line['quantity']} · EGP ${line['price']} each',
            ),
          _note('Delivery fee: EGP ${r['fee']}'),
          for (final next in ClinicShop.nextStatuses(
            r,
            manager: widget.manager,
          ))
            _button(
              next == 'Completed'
                  ? 'Confirm cash received & complete'
                  : next == 'Cancelled'
                  ? 'Cancel order'
                  : next,
              () => _act(
                (b) => ClinicShop.transition(
                  b,
                  r['id']!,
                  next,
                  manager: widget.manager,
                  ownerId: _ownerId,
                ),
              ),
              outline: next == 'Cancelled',
            ),
        ]),
    ];
  }

  Future<void> _settings(ClinicBranch branch) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _ClinicForm(
          title: 'Shop delivery settings',
          fields: const [
            _Field(
              'shopDelivery',
              'Home delivery',
              options: {'yes': 'Enabled', 'no': 'Pickup only'},
            ),
            _Field('shopFee', 'Flat delivery fee (EGP)'),
          ],
          initial: {
            'shopDelivery': branch.profile['shopDelivery'] ?? 'no',
            'shopFee': branch.profile['shopFee'] ?? '0',
          },
          save: (v) => _commit((b) {
            if (!['yes', 'no'].contains(v['shopDelivery'])) {
              throw const FormatException('Choose a delivery option.');
            }
            ClinicData.number(v['shopFee'], 'Delivery fee');
            b.profile.addAll(v);
            b.log('Shop settings updated');
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final branch = _branch;
    return fw.PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          title: const Text('Clinic shop'),
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            if (widget.manager && branch != null)
              IconButton(
                tooltip: 'Delivery settings',
                onPressed: _busy ? null : () => _settings(branch),
                icon: const Icon(Icons.settings),
              ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            key: ValueKey(_tab),
            padding: const EdgeInsets.all(16),
            children: [
              if (_busy) const LinearProgressIndicator(),
              if (_error.isNotEmpty)
                _card([
                  Text(
                    _error,
                    style: const TextStyle(color: Color(0xFFBA1A1A)),
                  ),
                ]),
              if (branch == null) ...[
                if (!_busy) _button('Retry', _load),
              ] else ...[
                _heading(branch.profile['branchName'] ?? 'Clinic'),
                _note(
                  'Retail supplies · Local demo · Separate from clinical stock',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final t in [
                      'Products',
                      if (!widget.manager) 'Cart',
                      'Orders',
                    ])
                      ChoiceChip(
                        label: Text(t == 'Cart' ? 'Cart ($_count)' : t),
                        selected: _tab == t,
                        onSelected: _busy ? null : (_) => _switch(t),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                ...(switch (_tab) {
                  'Orders' => _orders(branch),
                  'Cart' => _checkout(branch),
                  _ => _products(branch),
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Widget _shopPhoto(String path, {double height = 130}) => ClipRRect(
  borderRadius: BorderRadius.circular(12),
  child: SizedBox(
    height: height,
    child: path.isEmpty
        ? const ColoredBox(
            color: _peach,
            child: Center(
              child: Icon(Icons.shopping_bag_outlined, color: _rust, size: 40),
            ),
          )
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: _peach,
              child: Center(child: Icon(Icons.image_outlined, color: _rust)),
            ),
          ),
  ),
);

class _ShopProductForm extends StatefulWidget {
  const _ShopProductForm({required this.initial, required this.save});
  final ClinicRow initial;
  final Future<void> Function(ClinicRow) save;
  @override
  State<_ShopProductForm> createState() => _ShopProductFormState();
}

class _ShopProductFormState extends State<_ShopProductForm> {
  final _controllers = <String, TextEditingController>{};
  late String _category =
      widget.initial['category'] ?? ClinicShop.categories.first;
  late String _status = widget.initial['status'] ?? 'Hidden';
  late String _photo = widget.initial['photo'] ?? '';
  String? _newFile;
  bool _busy = false, _saved = false;
  String _error = '';
  static const _fields = {
    'name': 'Product name',
    'description': 'Description',
    'price': 'Price (EGP)',
    'stock': 'Available retail stock',
  };
  @override
  void initState() {
    super.initState();
    for (final key in _fields.keys) {
      _controllers[key] = TextEditingController(
        text: widget.initial[key] ?? '',
      );
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    if (!_saved && _newFile != null) {
      try {
        File(_newFile!).deleteSync();
      } catch (_) {
        /* Best effort. */
      }
    }
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Product photos',
            extensions: ['jpg', 'jpeg', 'png'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final ext = file.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png'].contains(ext) ||
          await file.length() > 5 * 1024 * 1024) {
        throw const FormatException('Choose a JPG or PNG up to 5 MB.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Invalid photo size.');
      }
      final dir = await getApplicationSupportDirectory();
      final target = File('${dir.path}/clinic-shop-${ClinicData.newId()}.$ext');
      await target.writeAsBytes(bytes, flush: true);
      if (!mounted) {
        await target.delete();
        return;
      }
      if (_newFile != null) {
        try {
          await File(_newFile!).delete();
        } catch (_) {
          /* Best effort. */
        }
      }
      setState(() {
        _newFile = target.path;
        _photo = target.path;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.save({
        for (final entry in _controllers.entries) entry.key: entry.value.text,
        'category': _category,
        'status': _status,
        'photo': _photo,
      });
      _saved = true;
      if (mounted) {
        setState(() => _busy = false);
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => _error = _ClinicOperationsState._message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => fw.PopScope(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(widget.initial.isEmpty ? 'Add product' : 'Edit product'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _shopPhoto(_photo),
            OutlinedButton(
              onPressed: _busy ? null : _pick,
              child: const Text('Choose product photo'),
            ),
            const Text(
              'Only non-prescription retail supplies. Do not list vaccines or prescription medicines.',
            ),
            for (final f in _fields.entries)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextField(
                  controller: _controllers[f.key],
                  enabled: !_busy,
                  maxLines: f.key == 'description' ? 3 : 1,
                  keyboardType: ['price', 'stock'].contains(f.key)
                      ? TextInputType.number
                      : TextInputType.text,
                  decoration: InputDecoration(labelText: f.value),
                ),
              ),
            const SizedBox(height: 12),
            const Text('Category'),
            Wrap(
              spacing: 6,
              children: [
                for (final c in ClinicShop.categories)
                  ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _category = c),
                  ),
              ],
            ),
            const Text('Visibility'),
            Wrap(
              spacing: 6,
              children: [
                for (final s in ['Hidden', 'Active'])
                  ChoiceChip(
                    label: Text(s),
                    selected: _status == s,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _status = s),
                  ),
              ],
            ),
            if (_error.isNotEmpty)
              Text(_error, style: const TextStyle(color: Color(0xFFBA1A1A))),
            if (_busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Save product'),
            ),
          ],
        ),
      ),
    ),
  );
}
