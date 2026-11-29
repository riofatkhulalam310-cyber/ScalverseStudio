<?php

return [
    'qris_merchant_name' => env('QRIS_MERCHANT_NAME', 'NSF TOURNAMENT, GAMING'),
    'qris_nmid' => env('QRIS_NMID', 'ID1025434891731'),
    'qris_image_url' => env('QRIS_IMAGE_URL', '/images/scaleverse/qris_merchant.jpg'),
    'supported_apps' => [
        'GoPay',
        'OVO',
        'DANA',
        'ShopeePay',
        'BCA',
        'Mandiri',
        'BNI',
        'BRI',
    ],
];
