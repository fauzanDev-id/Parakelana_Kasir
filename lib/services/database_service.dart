import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/service_model.dart';
import '../models/customer_model.dart';
import '../models/order_model.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._internal();
  DatabaseService._internal();

  bool _useFirebase = false;
  FirebaseFirestore? _firestore;
  String? currentUserId;

  bool get isFirebaseEnabled => _useFirebase;

  void setUserId(String userId) {
    currentUserId = userId;
  }

  Future<void> initialize() async {
    try {
      // Check if Firebase was successfully initialized in main.dart
      if (Firebase.apps.isNotEmpty) {
        _firestore = FirebaseFirestore.instance;
        _useFirebase = true;
        print("DatabaseService: Connected to Firebase Firestore.");
      } else {
        print("DatabaseService: Firebase not initialized. Using Offline/Mock Database.");
      }
    } catch (e) {
      print("DatabaseService init error: $e. Falling back to SharedPreferences Mock database.");
      _useFirebase = false;
    }
  }

  // Helper keys for local mock data
  static const String _keyUser = 'mock_user_profile';
  String get _keyServices => 'mock_services_${currentUserId ?? "default"}';
  String get _keyCustomers => 'mock_customers_${currentUserId ?? "default"}';
  String get _keyOrders => 'mock_orders_${currentUserId ?? "default"}';

  // ================= User / Shop Profile CRUD =================

  Future<UserModel?> getUserProfile(String userId) async {
    if (_useFirebase && _firestore != null) {
      try {
        final doc = await _firestore!.collection('users').doc(userId).get();
        if (doc.exists && doc.data() != null) {
          return UserModel.fromMap(doc.data()!);
        }
      } catch (e) {
        print("Firebase getUserProfile error: $e. Loading from local instead.");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_keyUser);
    if (userJson != null) {
      return UserModel.fromMap(json.decode(userJson));
    }
    return null;
  }

  Future<void> saveUserProfile(UserModel user) async {
    if (_useFirebase && _firestore != null) {
      try {
        await _firestore!.collection('users').doc(user.id).set(user.toMap());
      } catch (e) {
        print("Firebase saveUserProfile error: $e");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUser, json.encode(user.toMap()));
  }

  // ================= Services CRUD =================

  Future<List<ServiceModel>> getServices() async {
    if (currentUserId == null) return [];

    if (_useFirebase && _firestore != null) {
      try {
        final snapshot = await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('services')
            .get();
        return snapshot.docs.map((doc) => ServiceModel.fromMap(doc.data())).toList();
      } catch (e) {
        print("Firebase getServices error: $e. Loading from local instead.");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList(_keyServices) ?? [];
    return data.map((item) => ServiceModel.fromMap(json.decode(item))).toList();
  }

  Future<void> saveService(ServiceModel service) async {
    if (currentUserId == null) return;

    if (_useFirebase && _firestore != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('services')
            .doc(service.id)
            .set(service.toMap());
      } catch (e) {
        print("Firebase saveService error: $e");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final services = await getServices();
    final index = services.indexWhere((s) => s.id == service.id);
    if (index >= 0) {
      services[index] = service;
    } else {
      services.add(service);
    }
    await prefs.setStringList(
      _keyServices,
      services.map((s) => json.encode(s.toMap())).toList(),
    );
  }

  Future<void> deleteService(String serviceId) async {
    if (currentUserId == null) return;

    if (_useFirebase && _firestore != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('services')
            .doc(serviceId)
            .delete();
      } catch (e) {
        print("Firebase deleteService error: $e");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final services = await getServices();
    services.removeWhere((s) => s.id == serviceId);
    await prefs.setStringList(
      _keyServices,
      services.map((s) => json.encode(s.toMap())).toList(),
    );
  }

  // ================= Customers CRUD =================

  Future<List<CustomerModel>> getCustomers() async {
    if (currentUserId == null) return [];

    if (_useFirebase && _firestore != null) {
      try {
        final snapshot = await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('customers')
            .get();
        return snapshot.docs.map((doc) => CustomerModel.fromMap(doc.data())).toList();
      } catch (e) {
        print("Firebase getCustomers error: $e. Loading from local instead.");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList(_keyCustomers) ?? [];
    return data.map((item) => CustomerModel.fromMap(json.decode(item))).toList();
  }

  Future<void> saveCustomer(CustomerModel customer) async {
    if (currentUserId == null) return;

    if (_useFirebase && _firestore != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('customers')
            .doc(customer.id)
            .set(customer.toMap());
      } catch (e) {
        print("Firebase saveCustomer error: $e");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final customers = await getCustomers();
    final index = customers.indexWhere((c) => c.id == customer.id);
    if (index >= 0) {
      customers[index] = customer;
    } else {
      customers.add(customer);
    }
    await prefs.setStringList(
      _keyCustomers,
      customers.map((c) => json.encode(c.toMap())).toList(),
    );
  }

  Future<void> deleteCustomer(String customerId) async {
    if (currentUserId == null) return;

    if (_useFirebase && _firestore != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('customers')
            .doc(customerId)
            .delete();
      } catch (e) {
        print("Firebase deleteCustomer error: $e");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final customers = await getCustomers();
    customers.removeWhere((c) => c.id == customerId);
    await prefs.setStringList(
      _keyCustomers,
      customers.map((c) => json.encode(c.toMap())).toList(),
    );
  }

  // ================= Orders CRUD =================

  Future<List<OrderModel>> getOrders() async {
    if (currentUserId == null) return [];

    if (_useFirebase && _firestore != null) {
      try {
        final snapshot = await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('orders')
            .orderBy('createdAt', descending: true)
            .get();
        return snapshot.docs.map((doc) => OrderModel.fromMap(doc.data())).toList();
      } catch (e) {
        print("Firebase getOrders error: $e. Loading from local instead.");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList(_keyOrders) ?? [];
    final orders = data.map((item) => OrderModel.fromMap(json.decode(item))).toList();
    // Sort descending by date
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  Future<void> saveOrder(OrderModel order) async {
    if (currentUserId == null) return;

    if (_useFirebase && _firestore != null) {
      try {
        await _firestore!
            .collection('users')
            .doc(currentUserId)
            .collection('orders')
            .doc(order.id)
            .set(order.toMap());
      } catch (e) {
        print("Firebase saveOrder error: $e");
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final orders = await getOrders();
    final index = orders.indexWhere((o) => o.id == order.id);
    if (index >= 0) {
      orders[index] = order;
    } else {
      orders.add(order);
    }
    await prefs.setStringList(
      _keyOrders,
      orders.map((o) => json.encode(o.toMap())).toList(),
    );
  }

  // ================= Legacy Cleanup =================
  Future<void> cleanUpLegacyData() async {
    if (_useFirebase && _firestore != null) {
      try {
        print("Starting legacy data cleanup...");
        final collections = ['services', 'customers', 'orders'];
        for (var col in collections) {
          final snapshot = await _firestore!.collection(col).get();
          for (var doc in snapshot.docs) {
            await doc.reference.delete();
          }
          print("Legacy collection $col cleaned.");
        }
      } catch (e) {
        print("Legacy cleanup error: $e");
      }
    }
  }
}
