import 'product_model.dart';

class RentalItemModel {
  final int id;
  final int? categoryId;
  final String name;
  final String slug;
  final String sku;
  final String? series;
  final String? scale;
  final String? description;
  final String? imageUrl;
  final double dailyRate;
  final double depositAmount;
  final int totalUnits;
  final int availableUnitsToday;
  final bool isFeatured;
  final bool isActive;
  final CategoryModel? category;

  const RentalItemModel({
    required this.id,
    this.categoryId,
    required this.name,
    required this.slug,
    required this.sku,
    this.series,
    this.scale,
    this.description,
    this.imageUrl,
    required this.dailyRate,
    required this.depositAmount,
    required this.totalUnits,
    required this.availableUnitsToday,
    required this.isFeatured,
    required this.isActive,
    this.category,
  });

  factory RentalItemModel.fromJson(Map<String, dynamic> json) {
    return RentalItemModel(
      id: json['id'] as int,
      categoryId: json['category_id'] as int?,
      name: json['name'] as String,
      slug: json['slug'] as String,
      sku: json['sku'] as String? ?? '',
      series: json['series'] as String?,
      scale: json['scale'] as String?,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      dailyRate: (json['daily_rate'] as num).toDouble(),
      depositAmount: (json['deposit_amount'] as num?)?.toDouble() ?? 0,
      totalUnits: json['total_units'] as int? ?? 1,
      availableUnitsToday: json['available_units_today'] as int? ?? 0,
      isFeatured: json['is_featured'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      category: json['category'] != null
          ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
          : null,
    );
  }
}

class RentalAvailabilityResult {
  final int availableUnits;
  final int requestedQuantity;
  final bool isAvailable;
  final int durationDays;
  final double dailyRate;
  final double rentalSubtotal;
  final double depositTotal;
  final double totalCost;

  const RentalAvailabilityResult({
    required this.availableUnits,
    required this.requestedQuantity,
    required this.isAvailable,
    required this.durationDays,
    required this.dailyRate,
    required this.rentalSubtotal,
    required this.depositTotal,
    required this.totalCost,
  });

  factory RentalAvailabilityResult.fromJson(Map<String, dynamic> json) {
    final pricing = json['pricing'] as Map<String, dynamic>;
    return RentalAvailabilityResult(
      availableUnits: json['available_units'] as int? ?? 0,
      requestedQuantity: json['requested_quantity'] as int? ?? 1,
      isAvailable: json['is_available'] as bool? ?? false,
      durationDays: pricing['duration_days'] as int? ?? 1,
      dailyRate: (pricing['daily_rate'] as num).toDouble(),
      rentalSubtotal: (pricing['rental_subtotal'] as num).toDouble(),
      depositTotal: (pricing['deposit_total'] as num).toDouble(),
      totalCost: (pricing['total_cost'] as num).toDouble(),
    );
  }
}

class RentalBookingModel {
  final int id;
  final String bookingNumber;
  final int quantity;
  final String startDate;
  final String endDate;
  final int durationDays;
  final double dailyRate;
  final double depositAmount;
  final double totalCost;
  final String paymentMethod;
  final String paymentStatus;
  final String? paymentReference;
  final String? paymentProofImage;
  final String status;
  final String customerName;
  final String customerPhone;
  final String shippingAddress;
  final String? notes;
  final String? adminNotes;
  final String? itemName;
  final String? itemImageUrl;
  final String? itemScale;
  final String? customerEmail;
  final String? createdAt;

  const RentalBookingModel({
    required this.id,
    required this.bookingNumber,
    required this.quantity,
    required this.startDate,
    required this.endDate,
    required this.durationDays,
    required this.dailyRate,
    required this.depositAmount,
    required this.totalCost,
    this.paymentMethod = 'qris',
    this.paymentStatus = 'pending',
    this.paymentReference,
    this.paymentProofImage,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    required this.shippingAddress,
    this.notes,
    this.adminNotes,
    this.itemName,
    this.itemImageUrl,
    this.itemScale,
    this.customerEmail,
    this.createdAt,
  });

  factory RentalBookingModel.fromJson(Map<String, dynamic> json) {
    final item = json['rental_item'] as Map<String, dynamic>?;
    final cust = json['customer'] as Map<String, dynamic>?;
    return RentalBookingModel(
      id: json['id'] as int,
      bookingNumber: json['booking_number'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 1,
      startDate: json['start_date'] as String? ?? '',
      endDate: json['end_date'] as String? ?? '',
      durationDays: json['duration_days'] as int? ?? 1,
      dailyRate: (json['daily_rate'] as num).toDouble(),
      depositAmount: (json['deposit_amount'] as num?)?.toDouble() ?? 0,
      totalCost: (json['total_cost'] as num).toDouble(),
      paymentMethod: json['payment_method'] as String? ?? 'qris',
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      paymentReference: json['payment_reference'] as String?,
      paymentProofImage: json['payment_proof_image'] as String?,
      status: json['status'] as String? ?? 'pending',
      customerName: json['customer_name'] as String? ?? '',
      customerPhone: json['customer_phone'] as String? ?? '',
      shippingAddress: json['shipping_address'] as String? ?? '',
      notes: json['notes'] as String?,
      adminNotes: json['admin_notes'] as String?,
      itemName: item?['name'] as String?,
      itemImageUrl: item?['image_url'] as String?,
      itemScale: item?['scale'] as String?,
      customerEmail: cust?['email'] as String?,
      createdAt: json['created_at'] as String?,
    );
  }
}
