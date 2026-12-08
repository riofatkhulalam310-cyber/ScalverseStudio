<?php

namespace App\Services;

use App\Models\AppNotification;
use App\Models\Role;
use App\Models\User;

class NotificationHelper
{
    public static function notifyUser(
        int $userId,
        string $type,
        string $title,
        string $message,
        ?string $referenceType = null,
        ?int $referenceId = null,
    ): void {
        AppNotification::create([
            'user_id' => $userId,
            'type' => $type,
            'title' => $title,
            'message' => $message,
            'reference_type' => $referenceType,
            'reference_id' => $referenceId,
            'is_read' => false,
        ]);
    }

    public static function notifyAdmins(
        string $type,
        string $title,
        string $message,
        ?string $referenceType = null,
        ?int $referenceId = null,
    ): void {
        $adminIds = User::whereHas('role', fn ($q) => $q->whereIn('name', [Role::SUPER_ADMIN, Role::ADMIN]))
            ->where('is_active', true)
            ->pluck('id');

        foreach ($adminIds as $adminId) {
            self::notifyUser((int) $adminId, $type, $title, $message, $referenceType, $referenceId);
        }
    }
}
