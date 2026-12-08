<?php

use App\Http\Controllers\Api\V1\Admin\ActivityLogController;
use App\Http\Controllers\Api\V1\Admin\CartMonitoringController;
use App\Http\Controllers\Api\V1\Admin\CategoryController;
use App\Http\Controllers\Api\V1\Admin\DashboardController;
use App\Http\Controllers\Api\V1\Admin\OrderMonitoringController;
use App\Http\Controllers\Api\V1\Admin\PackageController as AdminPackageController;
use App\Http\Controllers\Api\V1\Admin\ProductController as AdminProductController;
use App\Http\Controllers\Api\V1\Admin\RentalBookingController as AdminRentalBookingController;
use App\Http\Controllers\Api\V1\Admin\RentalItemController as AdminRentalItemController;
use App\Http\Controllers\Api\V1\Auth\AuthController;
use App\Http\Controllers\Api\V1\Auth\PasswordResetController;
use App\Http\Controllers\Api\V1\Customer\CartController;
use App\Http\Controllers\Api\V1\Customer\CatalogController;
use App\Http\Controllers\Api\V1\Customer\NotificationController;
use App\Http\Controllers\Api\V1\Customer\OrderController;
use App\Http\Controllers\Api\V1\Customer\PackageCatalogController;
use App\Http\Controllers\Api\V1\Customer\PaymentController;
use App\Http\Controllers\Api\V1\Customer\RecommendationController;
use App\Http\Controllers\Api\V1\Customer\RentalBookingController;
use App\Http\Controllers\Api\V1\Customer\RentalCatalogController;
use App\Http\Controllers\Api\V1\Customer\ReviewController;
use App\Http\Controllers\Api\V1\Customer\ShippingAndCouponController;
use App\Http\Controllers\Api\V1\Customer\WishlistController;
use App\Http\Controllers\Api\V1\HealthController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', HealthController::class);

    // Public Catalog
    Route::prefix('catalog')->group(function () {
        Route::get('/home', [CatalogController::class, 'home']);
        Route::get('/categories', [CatalogController::class, 'categories']);
        Route::get('/products', [CatalogController::class, 'products']);
        Route::get('/products/featured', [CatalogController::class, 'featured']);
        Route::get('/products/{slug}', [CatalogController::class, 'show']);
    });

    // Public Packages & Diorama Bundles
    Route::prefix('packages')->group(function () {
        Route::get('/', [PackageCatalogController::class, 'index']);
        Route::get('/{slug}', [PackageCatalogController::class, 'show']);
    });

    // Public Miniature Rentals
    Route::prefix('rentals')->group(function () {
        Route::get('/', [RentalCatalogController::class, 'index']);
        Route::get('/{slug}', [RentalCatalogController::class, 'show']);
        Route::get('/{slug}/availability', [RentalCatalogController::class, 'availability']);
    });

    Route::get('/payment/qris', [PaymentController::class, 'qrisConfig']);
    Route::get('/shipping/rates', [ShippingAndCouponController::class, 'shippingRates']);
    Route::get('/coupons', [ShippingAndCouponController::class, 'coupons']);
    Route::get('/catalog/products/{slug}/reviews', [ReviewController::class, 'index']);
    Route::post('/interactions', [RecommendationController::class, 'track']);
    Route::get('/recommendations/fyp', [RecommendationController::class, 'fyp']);

    // Authentication
    Route::prefix('auth')->group(function () {
        Route::post('/register', [AuthController::class, 'register']);
        Route::post('/login', [AuthController::class, 'login']);
        Route::post('/admin/login', [AuthController::class, 'adminLogin']);
        Route::post('/forgot-password', [PasswordResetController::class, 'forgotPassword']);
        Route::post('/reset-password', [PasswordResetController::class, 'resetPassword']);

        Route::middleware('auth:sanctum')->group(function () {
            Route::get('/me', [AuthController::class, 'me']);
            Route::post('/logout', [AuthController::class, 'logout']);
            Route::post('/logout-all', [AuthController::class, 'logoutAll']);
        });
    });

    // Authenticated Customer E-Commerce, Checkout, Orders, Rentals, Wishlist
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/cart', [CartController::class, 'show']);
        Route::post('/cart/items', [CartController::class, 'addProduct']);
        Route::patch('/cart/items/{cartItem}', [CartController::class, 'updateProduct']);
        Route::delete('/cart/items/{cartItem}', [CartController::class, 'removeProduct']);
        Route::post('/cart/packages', [CartController::class, 'addPackage']);
        Route::patch('/cart/packages/{cartPackageItem}', [CartController::class, 'updatePackage']);
        Route::delete('/cart/packages/{cartPackageItem}', [CartController::class, 'removePackage']);

        Route::post('/checkout', [OrderController::class, 'checkout']);
        Route::get('/orders', [OrderController::class, 'index']);
        Route::get('/orders/{order}', [OrderController::class, 'show']);
        Route::post('/orders/{order}/confirm-payment', [PaymentController::class, 'confirmOrderPayment']);

        Route::get('/rental-bookings', [RentalBookingController::class, 'index']);
        Route::post('/rental-bookings', [RentalBookingController::class, 'store']);
        Route::patch('/rental-bookings/{rentalBooking}/cancel', [RentalBookingController::class, 'cancel']);
        Route::post('/rental-bookings/{rentalBooking}/confirm-payment', [PaymentController::class, 'confirmRentalPayment']);

        Route::get('/wishlist', [WishlistController::class, 'index']);
        Route::post('/wishlist/toggle', [WishlistController::class, 'toggle']);

        Route::post('/coupons/validate', [ShippingAndCouponController::class, 'validateCoupon']);
        Route::post('/products/{product}/reviews', [ReviewController::class, 'store']);

        Route::get('/notifications', [NotificationController::class, 'index']);
        Route::patch('/notifications/{notification}/read', [NotificationController::class, 'markRead']);
        Route::post('/notifications/read-all', [NotificationController::class, 'markAllRead']);
    });

    // Multi-Admin Management & Monitoring
    Route::prefix('admin')
        ->middleware(['auth:sanctum', 'role:super_admin,admin'])
        ->group(function () {
            Route::get('/me', [AuthController::class, 'me']);
            Route::get('/dashboard', DashboardController::class);

            Route::get('/carts', [CartMonitoringController::class, 'index']);
            Route::get('/carts/{cart}', [CartMonitoringController::class, 'show']);

            Route::get('/orders', [OrderMonitoringController::class, 'index']);
            Route::get('/orders/{order}', [OrderMonitoringController::class, 'show']);
            Route::patch('/orders/{order}/status', [OrderMonitoringController::class, 'updateStatus']);

            Route::get('/activity-logs', [ActivityLogController::class, 'index']);

            Route::apiResource('categories', CategoryController::class);
            Route::apiResource('products', AdminProductController::class);
            Route::patch('/products/{product}/stock', [AdminProductController::class, 'updateStock']);
            Route::apiResource('packages', AdminPackageController::class);
            Route::apiResource('rentals', AdminRentalItemController::class);

            Route::get('/rental-bookings', [AdminRentalBookingController::class, 'index']);
            Route::get('/rental-bookings/{rentalBooking}', [AdminRentalBookingController::class, 'show']);
            Route::patch('/rental-bookings/{rentalBooking}/status', [AdminRentalBookingController::class, 'updateStatus']);
        });
});
