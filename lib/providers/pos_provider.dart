import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/service_model.dart';
import '../models/customer_model.dart';
import '../models/order_model.dart';
import '../services/database_service.dart';

class PosProvider extends ChangeNotifier {
  List<ServiceModel> _services = [];
  List<CustomerModel> _customers = [];
  List<OrderModel> _orders = [];

  bool _isLoading = false;

  // Active Transaction Cart State
  final List<OrderItem> _cart = [];
  CustomerModel? _selectedCustomer;
  String _tempCustomerName = "";
  String _tempCustomerPhone = "";
  String _paymentMethod = 'CASH'; // 'CASH' or 'QRIS'

  // Getters
  List<ServiceModel> get services => _services;
  List<CustomerModel> get customers => _customers;
  List<OrderModel> get orders => _orders;
  bool get isLoading => _isLoading;

  List<OrderItem> get cart => _cart;
  CustomerModel? get selectedCustomer => _selectedCustomer;
  String get tempCustomerName => _tempCustomerName;
  String get tempCustomerPhone => _tempCustomerPhone;
  String get paymentMethod => _paymentMethod;

  double get cartTotal {
    return _cart.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  // Load all data from the database (no dummy seeding)
  Future<void> loadAllData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _services = await DatabaseService.instance.getServices();
      _customers = await DatabaseService.instance.getCustomers();
      _orders = await DatabaseService.instance.getOrders();
    } catch (e) {
      print("Error loading POS data: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  // Clear all in-memory data (used on logout)
  void clearAllData() {
    _services = [];
    _customers = [];
    _orders = [];
    _cart.clear();
    _selectedCustomer = null;
    _paymentMethod = 'CASH';
    notifyListeners();
  }

  // ================= Services CRUD Operations =================

  Future<void> addOrUpdateService(ServiceModel service) async {
    await DatabaseService.instance.saveService(service);
    await loadAllData();
  }

  Future<void> deleteService(String serviceId) async {
    await DatabaseService.instance.deleteService(serviceId);
    await loadAllData();
  }

  // ================= Customers CRUD Operations =================

  Future<void> addOrUpdateCustomer(CustomerModel customer) async {
    await DatabaseService.instance.saveCustomer(customer);
    await loadAllData();
  }

  Future<void> deleteCustomer(String customerId) async {
    await DatabaseService.instance.deleteCustomer(customerId);
    await loadAllData();
  }

  // ================= Cart Operations =================



  void setPaymentMethod(String method) {
    _paymentMethod = method;
    notifyListeners();
  }

  void addToCart(ServiceModel service, double qty) {
    final index = _cart.indexWhere((item) => item.serviceId == service.id);
    if (index >= 0) {
      final currentQty = _cart[index].qty;
      final newQty = currentQty + qty;
      if (newQty <= 0) {
        _cart.removeAt(index);
      } else {
        _cart[index] = OrderItem(
          serviceId: service.id,
          serviceName: service.name,
          price: service.price,
          qty: newQty,
          subtotal: service.price * newQty,
        );
      }
    } else if (qty > 0) {
      _cart.add(OrderItem(
        serviceId: service.id,
        serviceName: service.name,
        price: service.price,
        qty: qty,
        subtotal: service.price * qty,
      ));
    }
    notifyListeners();
  }

  void removeFromCart(String serviceId) {
    _cart.removeWhere((item) => item.serviceId == serviceId);
    notifyListeners();
  }

  void selectCustomer(CustomerModel? customer) {
    _selectedCustomer = customer;
    if (customer != null) {
      _tempCustomerName = customer.name;
      _tempCustomerPhone = customer.phone;
    } else {
      _tempCustomerName = "";
      _tempCustomerPhone = "";
    }
    notifyListeners();
  }

  void setTempCustomerName(String name) {
    _tempCustomerName = name;
    notifyListeners();
  }

  void setTempCustomerPhone(String phone) {
    _tempCustomerPhone = phone;
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _selectedCustomer = null;
    _tempCustomerName = "";
    _tempCustomerPhone = "";
    _paymentMethod = 'CASH';
    notifyListeners();
  }

  // ================= Checkout / Save Order =================

  Future<OrderModel?> checkout() async {
    if (_cart.isEmpty) return null;
    
    // Auto handle customer creation / temporary customer
    if (_selectedCustomer == null) {
      final name = _tempCustomerName.isNotEmpty ? _tempCustomerName : 'Umum / Walk-in';
      final phone = _tempCustomerPhone.isNotEmpty ? _tempCustomerPhone : '-';
      
      _selectedCustomer = CustomerModel(
        id: const Uuid().v4(),
        name: name,
        phone: phone,
        createdAt: DateTime.now(),
      );
      
      // Save it as a new customer if it has a real name
      if (name != 'Umum / Walk-in') {
         await DatabaseService.instance.saveCustomer(_selectedCustomer!);
         _customers.add(_selectedCustomer!);
      }
    }

    final uuid = const Uuid();
    final now = DateTime.now();
    final invoiceNumber = 'INV-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour}${now.minute}${now.second}';

    final newOrder = OrderModel(
      id: uuid.v4(),
      invoiceNumber: invoiceNumber,
      customerId: _selectedCustomer!.id,
      customerName: _selectedCustomer!.name,
      customerPhone: _selectedCustomer!.phone,
      items: List.from(_cart),
      totalAmount: cartTotal,
      paymentMethod: _paymentMethod,
      status: 'PROSES', // Default status: Diproses
      createdAt: now,
      updatedAt: now,
    );

    await DatabaseService.instance.saveOrder(newOrder);
    clearCart();
    await loadAllData();
    return newOrder;
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index >= 0) {
      final updatedOrder = _orders[index].copyWith(
        status: newStatus,
        updatedAt: DateTime.now(),
      );
      await DatabaseService.instance.saveOrder(updatedOrder);
      await loadAllData();
    }
  }

  // ================= Dashboard Stats & Reporting =================

  double get todaySales {
    final today = DateTime.now();
    return _orders
        .where((o) => o.createdAt.year == today.year && o.createdAt.month == today.month && o.createdAt.day == today.day)
        .fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  double get monthlySales {
    final today = DateTime.now();
    return _orders
        .where((o) => o.createdAt.year == today.year && o.createdAt.month == today.month)
        .fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  int get todayTransactionCount {
    final today = DateTime.now();
    return _orders
        .where((o) => o.createdAt.year == today.year && o.createdAt.month == today.month && o.createdAt.day == today.day)
        .length;
  }

  int get pendingTransactionCount {
    return _orders.where((o) => o.status == 'PENDING' || o.status == 'PROSES').length;
  }

  // Get daily sales for last 7 days (used in dashboard)
  Map<String, double> get last7DaysSales {
    final Map<String, double> data = {};
    final now = DateTime.now();
    
    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final key = '${day.day}/${day.month}';
      data[key] = 0.0;
    }

    for (var order in _orders) {
      final age = now.difference(order.createdAt).inDays;
      if (age >= 0 && age < 7) {
        final key = '${order.createdAt.day}/${order.createdAt.month}';
        if (data.containsKey(key)) {
          data[key] = data[key]! + order.totalAmount;
        }
      }
    }
    return data;
  }

  // ================= Advanced Reporting (For Report Screen) =================

  // Get orders filtered by date range (inclusive of start day, exclusive of end day's midnight)
  List<OrderModel> getOrdersByDateRange(DateTime start, DateTime end) {
    // Adjust end date to include the whole end day (up to 23:59:59)
    final adjustedEnd = DateTime(end.year, end.month, end.day, 23, 59, 59);
    final adjustedStart = DateTime(start.year, start.month, start.day);
    
    return _orders.where((o) => 
      o.createdAt.isAfter(adjustedStart.subtract(const Duration(seconds: 1))) && 
      o.createdAt.isBefore(adjustedEnd.add(const Duration(seconds: 1)))
    ).toList();
  }

  // Get orders filtered by a specific month
  List<OrderModel> getOrdersByMonth(DateTime month) {
    return _orders.where((o) => 
      o.createdAt.year == month.year && o.createdAt.month == month.month
    ).toList();
  }

  // Aggregation helpers for a given list of orders
  double getTotalSalesFrom(List<OrderModel> orders) {
    return orders.fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  double getCashSalesFrom(List<OrderModel> orders) {
    return orders.where((o) => o.paymentMethod == 'CASH').fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  double getQrisSalesFrom(List<OrderModel> orders) {
    return orders.where((o) => o.paymentMethod == 'QRIS').fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  // Group orders by day for charting and table
  // Returns a Map where key is 'dd/MM' and value is a map of details
  Map<String, Map<String, dynamic>> getDailyDetailsFrom(List<OrderModel> orders, DateTime start, DateTime end) {
    final Map<String, Map<String, dynamic>> data = {};
    
    // Normalize dates to just Year, Month, Day
    final adjustedStart = DateTime(start.year, start.month, start.day);
    final adjustedEnd = DateTime(end.year, end.month, end.day);
    
    // Safety limit to avoid infinite loops if dates are swapped
    if (adjustedStart.isAfter(adjustedEnd)) return data;
    
    // Fill all dates in range with 0 to ensure continuity
    DateTime current = adjustedStart;
    while (!current.isAfter(adjustedEnd)) {
      final key = '${current.day}/${current.month}';
      data[key] = {
        'dateObj': current,
        'orderCount': 0,
        'cashAmount': 0.0,
        'qrisAmount': 0.0,
        'totalAmount': 0.0,
      };
      current = current.add(const Duration(days: 1));
    }

    // Populate actual data
    for (var order in orders) {
      final key = '${order.createdAt.day}/${order.createdAt.month}';
      if (data.containsKey(key)) {
        data[key]!['orderCount'] = (data[key]!['orderCount'] as int) + 1;
        data[key]!['totalAmount'] = (data[key]!['totalAmount'] as double) + order.totalAmount;
        if (order.paymentMethod == 'CASH') {
          data[key]!['cashAmount'] = (data[key]!['cashAmount'] as double) + order.totalAmount;
        } else if (order.paymentMethod == 'QRIS') {
          data[key]!['qrisAmount'] = (data[key]!['qrisAmount'] as double) + order.totalAmount;
        }
      }
    }

    return data;
  }
}
