<?php

namespace App\Services;

class ShippingCalculator
{
    public static function ratesForProvince(?string $province): array
    {
        $prov = strtolower(trim((string) $province));
        $zone = self::zoneMultiplier($prov);

        return [
            [
                'courier' => 'JNE',
                'service' => 'REG',
                'label' => 'JNE Reguler (2–4 hari)',
                'estimated_days' => '2–4 hari',
                'cost' => (float) (18000 + $zone * 9000),
            ],
            [
                'courier' => 'JNE',
                'service' => 'YES',
                'label' => 'JNE YES (1–2 hari)',
                'estimated_days' => '1–2 hari',
                'cost' => (float) (32000 + $zone * 12000),
            ],
            [
                'courier' => 'J&T',
                'service' => 'EZ',
                'label' => 'J&T Express EZ (2–3 hari)',
                'estimated_days' => '2–3 hari',
                'cost' => (float) (19000 + $zone * 8500),
            ],
            [
                'courier' => 'SiCepat',
                'service' => 'BEST',
                'label' => 'SiCepat BEST (1–2 hari)',
                'estimated_days' => '1–2 hari',
                'cost' => (float) (24000 + $zone * 9500),
            ],
            [
                'courier' => 'Studio Pickup',
                'service' => 'PICKUP',
                'label' => 'Ambil Langsung di ScaleVerse Studio (Gratis)',
                'estimated_days' => 'Hari yang sama',
                'cost' => 0.0,
            ],
        ];
    }

    public static function resolveCost(?string $province, ?string $courier, ?string $service): ?array
    {
        if (! $courier && ! $service) {
            return null;
        }
        $c = strtolower(trim((string) $courier));
        $s = strtolower(trim((string) $service));

        foreach (self::ratesForProvince($province) as $option) {
            $matchCourier = $c === '' || strtolower($option['courier']) === $c;
            $matchService = $s === '' || strtolower($option['service']) === $s;
            if ($matchCourier && $matchService) {
                return $option;
            }
        }

        return null;
    }

    private static function zoneMultiplier(string $province): int
    {
        if ($province === '' || str_contains($province, 'jakarta') || str_contains($province, 'banten') || str_contains($province, 'jawa barat')) {
            return 0;
        }
        if (str_contains($province, 'jawa') || str_contains($province, 'yogyakarta')) {
            return 1;
        }
        if (str_contains($province, 'bali') || str_contains($province, 'sumatera') || str_contains($province, 'lampung')) {
            return 2;
        }
        return 3;
    }
}
