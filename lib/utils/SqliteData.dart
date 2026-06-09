import 'dart:async';
import 'dart:io';
import 'package:project/cubit/settings/settingsCubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

//this class use for connect with sql database and insert data and fetch data from database

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper.internal();

  factory DatabaseHelper() => _instance;

  final String CART_TABLE = 'tblcart';
  final String SAVEFORLATER_TABLE = 'tblsaveforlater';
  final String FAVORITE_TABLE = 'tblfavorite';

  final String PID = 'PID';
  final String VID = 'VID';
  final String QTY = 'QTY';
  final String ADDONID = 'ADDONID';
  final String ADDONQTY = 'ADDONQTY';
  final String TOTAL = 'TOTAL';
  final String RESTAURANTID = 'RESTAURANTID';
  final String CITYID = 'CITYID';

  // Database version - increment this when schema changes
  static const int DATABASE_VERSION = 2;

  static Database? _db;

  DatabaseHelper.internal();

  Future<Database?> get db async {
    if (_db != null) {
      return _db;
    }
    _db = await initDb();

    return _db;
  }

  //connect with sql database
  Future<Database> initDb() async {
    var databasesPath = await getDatabasesPath();
    var path = join(databasesPath, "eRestro.db");

    // Check if the database exists
    var exists = await databaseExists(path);
    if (!exists) {
      print("database***Creating new copy from asset");

      // Make sure the parent directory exists
      try {
        await Directory(dirname(path)).create(recursive: true);
      } catch (_) {}

      // Copy from asset
      ByteData data = await rootBundle.load(join("assets", "eRestro.db"));
      List<int> bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

      // Write and flush the bytes written
      await File(path).writeAsBytes(bytes, flush: true);
    } else {
      print("database***Opening existing database");
    }

    // Open the database with version and migration support
    var db = await openDatabase(
      path,
      version: DATABASE_VERSION,
      onUpgrade: _onUpgrade,
      onCreate: _onCreate,
    );

    return db;
  }

  // Called when database is created for the first time (fresh install)
  Future<void> _onCreate(Database db, int version) async {
    print("database***onCreate called with version $version");
    // For fresh installs, the database from assets already has the schema
    // But we should ensure CITYID column exists
    await _ensureCityIdColumn(db);
  }

  // Called when database version is upgraded (app update)
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    print("database***onUpgrade from version $oldVersion to $newVersion");

    // Migration from version 1 to version 2 (adding CITYID column)
    if (oldVersion < 2) {
      print("database***Migrating to version 2: Adding CITYID column");
      await _ensureCityIdColumn(db);
    }

    // Future migrations can be added here
    // if (oldVersion < 3) {
    //   await _migrateToVersion3(db);
    // }
  }

  // Helper method to safely add CITYID column
  Future<void> _ensureCityIdColumn(Database db) async {
    try {
      // Check if column exists by attempting to query it
      await db.rawQuery("SELECT $CITYID FROM $CART_TABLE LIMIT 1");
      print("database***CITYID column already exists in $CART_TABLE");
    } catch (e) {
      // Column doesn't exist, add it
      print("database***Adding CITYID column to $CART_TABLE");
      await db.execute("ALTER TABLE $CART_TABLE ADD COLUMN $CITYID TEXT");
      print("database***CITYID column added successfully to $CART_TABLE");
    }
  }

  //insert cart data in table
  Future insertCart(
      String pid, String vid, String qty, String addOnId, String addOnQty, String total, String restaurantId, String cityId, BuildContext context) async {
    var dbClient = await db;
    String? check;

    print("═══════════════════════════════════════════════════");
    print("📦 INSERTCART CALLED - Not Logged In User");
    print("═══════════════════════════════════════════════════");
    print("🆕 Incoming cityId: $cityId (from CityDeliverableCubit)");
    print("📍 Product: PID=$pid, VID=$vid, QTY=$qty");

    // Check if cart has items from a different city
    String? existingCityId = await getCartCityId();
    print("🏪 Existing cart cityId: ${existingCityId.isEmpty ? 'EMPTY CART' : existingCityId}");

    // If cart has items and cityId is different, clear the cart
    if (existingCityId.isNotEmpty && existingCityId != cityId) {
      print("⚠️  CITY MISMATCH DETECTED!");
      print("   Old City: $existingCityId → New City: $cityId");
      print("🧹 CLEARING OLD CART...");
      await clearCart();
      print("✅ Cart cleared successfully");
    } else if (existingCityId.isEmpty) {
      print("✅ First item - No city check needed");
    } else {
      print("✅ Same city - Adding to existing cart");
    }

    check = await checkCartItemExists(pid, vid);

    if (check != "0") {
      print("🔄 Product exists in cart - Updating quantity");
      updateCart(pid, vid, qty, addOnId, addOnQty, total, cityId);
      await getTotalCartCount(context);
    } else {
      print("➕ Inserting new product to cart with cityId: $cityId");
      String query =
          "INSERT INTO $CART_TABLE ($PID,$VID,$QTY,$ADDONID,$ADDONQTY,$TOTAL,$RESTAURANTID,$CITYID) SELECT '$pid','$vid','$qty','$addOnId','$addOnQty','$total','$restaurantId','$cityId' WHERE NOT EXISTS(SELECT $PID,$VID FROM $CART_TABLE WHERE $PID = '$pid' AND $VID='$vid' AND $ADDONID ='$addOnId')";
      dbClient!.execute(query);
      print("✅ Product inserted successfully");
      await getTotalCartCount(context);
    }
    print("═══════════════════════════════════════════════════\n");
  }

  updateCart(String pid, String vid, String qty, String addOnId, String addOnQty, String total, String cityId) async {
    final db1 = await db;
    Map<String, dynamic> row = {
      DatabaseHelper._instance.QTY: qty,
      DatabaseHelper._instance.ADDONQTY: addOnQty,
      DatabaseHelper._instance.TOTAL: total,
      DatabaseHelper._instance.ADDONID: addOnId,
      DatabaseHelper._instance.CITYID: cityId,
    };

    db1!.update(CART_TABLE, row, where: "$VID = ? AND $PID = ?", whereArgs: [vid, pid]);
    var updatedata = await checkCartItemExists(pid, vid);
    print("update:$qty----$vid----$updatedata");
  }

  removeCart(String vid, String pid, BuildContext context) async {
    final db1 = await db;

    db1!.rawQuery("DELETE FROM $CART_TABLE WHERE $VID = ? AND $PID = ?", [vid, pid]);
    await getTotalCartCount(context);
  }

  clearCart() async {
    final db1 = await db;
    db1!.execute("DELETE FROM $CART_TABLE");
  }

  Future<String?> checkCartItemExists(String pid, String vid) async {
    final db1 = await db;
    var result = await db1!.rawQuery("SELECT * FROM $CART_TABLE WHERE $VID = ? AND $PID = ?", [vid, pid]);
    if (result.isNotEmpty) {
      return result[0][QTY].toString();
    } else {
      return "0";
    }
  }

  Future<List<String>?> getVariantItemData(String pid, String vid) async {
    final db1 = await db;
    List<String> addOnId = [];
    List<Map> result = await db1!.rawQuery("SELECT * FROM $CART_TABLE WHERE $VID = ? AND $PID = ?", [vid, pid]);
    if (result.isNotEmpty) {
      for (var row in result) {
        addOnId.add(row[ADDONID]);
      }
      print("addOnId:$addOnId");
      return addOnId;
    } else {
      return [];
    }
  }

  Future<Map> getCart() async {
    Map data = {};
    List<String> ids = [];
    List<String> addOnIds = [];
    final db1 = await db;

    List<Map> result = await db1!.query(DatabaseHelper._instance.CART_TABLE);

    for (var row in result) {
      ids.add(row[VID]);
      addOnIds.add(row[ADDONID]);
    }
    data[VID] = ids;
    data[ADDONID] = addOnIds;

    return data;
  }

  Future<Map> getCartData() async {
    Map data = {};
    final db1 = await db;

    List<Map> result = await db1!.query(DatabaseHelper._instance.CART_TABLE);
    print(result.toString());
    result.forEach((element) {
      data.addAll({element[VID]: element[ADDONID]});
    });

    return data;
  }

  getTotalCartCount(BuildContext context) async {
    final db1 = await db;

    List<Map> result = await db1!.query(DatabaseHelper._instance.CART_TABLE);

    double? total = 0.0, totalData = 0.0;
    for (int i = 0; i < result.length; i++) {
      total = (double.parse(result[i]["TOTAL"]));
      totalData = totalData! + total;
    }

    if (result.isNotEmpty) {
      await context.read<SettingsCubit>().setCartCount(result.length.toString());
      await context.read<SettingsCubit>().setCartTotal(totalData.toString());
      await context.read<SettingsCubit>().setRestaurantId(result[0]["RESTAURANTID"].toString());
    }
  }

  Future<List<Map>> getOffCart() async {
    final db1 = await db;

    List<Map> result = await db1!.query(DatabaseHelper._instance.CART_TABLE);

    return result;
  }

  // Get cityId from the first item in cart
  Future<String> getCartCityId() async {
    final db1 = await db;

    List<Map> result = await db1!.query(DatabaseHelper._instance.CART_TABLE);

    if (result.isNotEmpty && result[0][CITYID] != null) {
      String cityId = result[0][CITYID].toString();
      print("🔍 getCartCityId() → Found cityId: $cityId (from ${result.length} cart items)");
      return cityId;
    }
    print("🔍 getCartCityId() → Cart is empty, returning empty string");
    return "";
  }

  //close connection of database
  Future close() async {
    var dbClient = await db;
    return dbClient!.close();
  }
}
