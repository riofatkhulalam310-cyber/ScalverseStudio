<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AdminActivityLog;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ActivityLogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $logs = AdminActivityLog::with('admin:id,name,email')->latest()->paginate($request->integer('per_page', 20));
        return response()->json(['success' => true, 'data' => $logs->through(fn ($log) => ['id' => $log->id, 'admin' => ['id' => $log->admin?->id, 'name' => $log->admin?->name, 'email' => $log->admin?->email], 'action' => $log->action, 'description' => $log->description, 'created_at' => $log->created_at?->toISOString()]), 'meta' => ['current_page' => $logs->currentPage(), 'last_page' => $logs->lastPage(), 'per_page' => $logs->perPage(), 'total' => $logs->total()]]);
    }
}
