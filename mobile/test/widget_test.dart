import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scaleverse_studio/core/network/api_client.dart';
import 'package:scaleverse_studio/core/services/app_services.dart';
import 'package:scaleverse_studio/core/theme/app_theme.dart';
import 'package:scaleverse_studio/data/models/order_model.dart';
import 'package:scaleverse_studio/data/models/product_model.dart';
import 'package:scaleverse_studio/data/repositories/admin_repository.dart';
import 'package:scaleverse_studio/data/repositories/recommendation_repository.dart';
import 'package:scaleverse_studio/presentation/screens/admin/admin_order_management_screen.dart';
import 'package:scaleverse_studio/presentation/screens/auth/login_screen.dart';
import 'package:scaleverse_studio/presentation/screens/customer/home_screen.dart';
import 'package:scaleverse_studio/presentation/screens/customer/qris_payment_screen.dart';
import 'package:scaleverse_studio/presentation/widgets/product_card.dart';
import 'package:scaleverse_studio/presentation/widgets/scaleverse_footer.dart';

class _StubAdminRepository extends AdminRepository {
  _StubAdminRepository() : super(apiClient: ApiClient());

  @override
  Future<Map<String, dynamic>> orders({
    String? search,
    String? status,
    String? paymentStatus,
    bool needsApproval = false,
    int page = 1,
    int perPage = 50,
  }) async {
    return {
      'success': true,
      'data': {
        'current_page': 1,
        'data': [
          {
            'id': 42,
            'order_number': 'SVS-20261129-QRIS42',
            'customer': {
              'id': 5,
              'name': 'Ryu Collector',
              'email': 'ryu@scaleverse.test',
              'phone': '081234567890',
            },
            'payment_method': 'qris',
            'payment_status': 'awaiting_verification',
            'payment_reference': 'GOPAY-998811',
            'payment_proof_image':
                'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
            'shipping_courier': 'JNE',
            'shipping_service': 'REG',
            'status': 'pending',
            'total_amount': 850000,
            'item_count': 1,
            'items': [
              {
                'id': 1,
                'product_name': 'Itachi Uchiha Akatsuki Ver.',
                'quantity': 1,
                'subtotal': 850000,
              },
            ],
            'shipping_address': 'Jl. Sudirman No. 1',
            'shipping_city': 'Jakarta',
            'created_at': '2026-11-28T18:00:00Z',
          },
        ],
      },
    };
  }
}

void main() {
  const viewports = <String, Size>{
    'Android 360x800': Size(360, 800),
    'iPhone 375x812': Size(375, 812),
    'iPad 768x1024': Size(768, 1024),
    'Desktop 1440x900': Size(1440, 900),
  };

  for (final entry in viewports.entries) {
    testWidgets('Storefront widgets render without overflow on ${entry.key}', (tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final services = AppServices();

      // Test LoginScreen on this viewport
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: LoginScreen(services: services),
        ),
      );
      expect(find.text('SCALEVERSE'), findsOneWidget);

      // Test HomeScreen shell (Navbar + BottomNav on mobile/tablet + FAB)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: HomeScreen(services: services),
        ),
      );
      await tester.pump();
      expect(find.text('SCALEVERSE'), findsOneWidget);

      // Test ScaleverseFooter on this viewport
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ScaleverseFooter(
                onShopTap: () {},
                onRentalsTap: () {},
                onPackagesTap: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('SERVICES'), findsOneWidget);
    });
  }

  testWidgets('ProductCard renders title, discount price, and stock badge', (tester) async {
    const product = ProductModel(
      id: 1,
      name: 'Itachi Uchiha Akatsuki Ver.',
      slug: 'itachi-uchiha',
      sku: 'SVS-ITACHI',
      series: 'Naruto Shippuden',
      price: 850000,
      compareAtPrice: 1000000,
      discountPercent: 15,
      stock: 5,
      isFeatured: true,
      isLowStock: true,
      images: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: SizedBox(
            width: 170,
            height: 265,
            child: ProductCard(product: product),
          ),
        ),
      ),
    );

    expect(find.text('Itachi Uchiha Akatsuki Ver.'), findsOneWidget);
    expect(find.text('Rp 850.000'), findsOneWidget);
    expect(find.text('Rp 1.000.000'), findsOneWidget);
    expect(find.text('LOW STOCK'), findsOneWidget);
  });

  testWidgets('QrisPaymentScreen renders cleanly on mobile and desktop', (tester) async {
    final services = AppServices();

    for (final size in const [Size(375, 812), Size(1440, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: QrisPaymentScreen(
            services: services,
            referenceId: 1,
            referenceNumber: 'SVS-20261129-DEMO01',
            amount: 850000,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pembayaran QRIS'), findsOneWidget);
      expect(find.text('Rp 850.000'), findsOneWidget);
      expect(find.textContaining('NSF TOURNAMENT, GAMING'), findsOneWidget);
      expect(find.text('Unggah Foto Bukti Transfer'), findsOneWidget);
    }
  });

  test('OrderModel.fromJson parses shipping, coupon, tracking, and payment proof fields', () {
    final order = OrderModel.fromJson({
      'id': 99,
      'order_number': 'SVS-20261208-TEST',
      'shipping_courier': 'JNE',
      'shipping_service': 'REG',
      'tracking_number': 'JNE12345678',
      'coupon_code': 'SCALEVERSENEW',
      'discount_amount': 50000,
      'payment_method': 'qris',
      'payment_status': 'awaiting_verification',
      'payment_proof_image': 'data:image/jpeg;base64,abc123',
      'status': 'shipped',
      'subtotal': 500000,
      'shipping_cost': 18000,
      'total_amount': 468000,
      'items': [],
    });

    expect(order.shippingCourier, 'JNE');
    expect(order.shippingService, 'REG');
    expect(order.trackingNumber, 'JNE12345678');
    expect(order.couponCode, 'SCALEVERSENEW');
    expect(order.discountAmount, 50000);
    expect(order.paymentProofImage, 'data:image/jpeg;base64,abc123');
    expect(order.shippingCost, 18000);
    expect(order.totalAmount, 468000);
  });

  test('AdminRepository.extractItems handles both direct list and Laravel paginator envelope', () {
    final direct = AdminRepository.extractItems({
      'data': [
        {'id': 1, 'order_number': 'SVS-1'},
      ],
    });
    expect(direct.length, 1);
    expect(direct.first['order_number'], 'SVS-1');

    final paginated = AdminRepository.extractItems({
      'data': {
        'current_page': 1,
        'data': [
          {'id': 2, 'order_number': 'SVS-2'},
        ],
      },
    });
    expect(paginated.length, 1);
    expect(paginated.first['order_number'], 'SVS-2');
  });

  testWidgets('AdminOrderManagementScreen renders paginated orders with Accept/Reject buttons', (tester) async {
    final repo = _StubAdminRepository();

    for (final size in const [Size(360, 800), Size(1440, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: AdminOrderManagementScreen(
            repository: repo,
            enableAutoRefresh: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('SVS-20261129-QRIS42'), findsOneWidget);
      expect(find.textContaining('Ryu Collector'), findsOneWidget);
      expect(find.textContaining('GOPAY-998811'), findsOneWidget);
      expect(find.text('Export CSV'), findsOneWidget);
      expect(find.text('Lihat Bukti Transfer'), findsOneWidget);
      expect(find.text('Terima / Accept'), findsOneWidget);
      expect(find.text('Tolak'), findsOneWidget);
    }
  });

  test('ProductModel and DominantIntentModel parse FYP recommendation fields', () {
    final prod = ProductModel.fromJson({
      'id': 21,
      'category_id': 4,
      'sub_category': 'mecha-diecast',
      'title': 'Gundam Barbatos Lupus Rex — Metal Robot Spirits',
      'slug': 'gundam-barbatos-metal-robot',
      'sku': 'BAN-BARBATOS-MRS',
      'tags': ['gundam', 'diecast', 'mecha'],
      'price': 2190000,
      'stock': 7,
      'sales_count': 68,
      'is_featured': false,
      'is_low_stock': false,
      'relevance_score': 14.25,
      'match_reason': 'recent_purchase_category',
      'blend_bucket': 'dominant',
      'images': [],
    });

    expect(prod.subCategory, 'mecha-diecast');
    expect(prod.tags, ['gundam', 'diecast', 'mecha']);
    expect(prod.relevanceScore, 14.25);
    expect(prod.matchReason, 'recent_purchase_category');
    expect(prod.blendBucket, 'dominant');

    final intent = DominantIntentModel.fromJson({
      'category': 'Diecast',
      'category_slug': 'diecast',
      'last_keywords': ['gundam barbatos'],
      'is_cold_start': false,
      'interactions_analyzed': 3,
    });
    expect(intent.category, 'Diecast');
    expect(intent.categorySlug, 'diecast');
    expect(intent.lastKeywords, ['gundam barbatos']);
    expect(intent.isColdStart, false);
    expect(intent.interactionsAnalyzed, 3);
  });
}
