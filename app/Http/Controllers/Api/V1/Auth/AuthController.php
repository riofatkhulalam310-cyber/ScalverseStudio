<?php

namespace App\Http\Controllers\Api\V1\Auth;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\Auth\LoginRequest;
use App\Http\Requests\Api\V1\Auth\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Models\Role;
use App\Models\User;
use App\Services\ActivityLogger;
use App\Services\RecommendationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        $customerRole = Role::where('name', Role::CUSTOMER)->firstOrFail();

        $user = User::create([
            'role_id' => $customerRole->id,
            'name' => $request->string('name')->toString(),
            'email' => $request->string('email')->lower()->toString(),
            'phone' => $request->input('phone'),
            'password' => $request->string('password')->toString(),
            'is_active' => true,
        ]);

        $user->load('role');

        $tokenName = $request->input('device_name', 'scaleverse-mobile');
        $token = $user->createToken($tokenName)->plainTextToken;

        $guestSession = $request->input('session_id') ?? $request->input('device_id') ?? $request->header('X-Device-Id');
        if ($guestSession) {
            app(RecommendationService::class)->mergeGuestInteractions((string) $guestSession, $user->id);
        }

        return response()->json([
            'success' => true,
            'message' => 'Registration successful.',
            'data' => [
                'user' => new UserResource($user),
                'token' => $token,
                'token_type' => 'Bearer',
            ],
        ], 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        return $this->attemptLogin($request, adminOnly: false);
    }

    public function adminLogin(LoginRequest $request): JsonResponse
    {
        return $this->attemptLogin($request, adminOnly: true);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load('role');

        return response()->json([
            'success' => true,
            'message' => 'Authenticated user profile.',
            'data' => new UserResource($user),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logged out successfully.',
        ]);
    }

    public function logoutAll(Request $request): JsonResponse
    {
        $request->user()->tokens()->delete();

        return response()->json([
            'success' => true,
            'message' => 'Logged out from all devices.',
        ]);
    }

    private function attemptLogin(LoginRequest $request, bool $adminOnly): JsonResponse
    {
        $email = $request->string('email')->lower()->toString();
        $user = User::with('role')->where('email', $email)->first();

        if (! $user || ! Hash::check($request->string('password')->toString(), $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid email or password.',
            ], 401);
        }

        if (! $user->is_active) {
            return response()->json([
                'success' => false,
                'message' => 'Your account has been deactivated. Please contact support.',
            ], 403);
        }

        if ($adminOnly && ! $user->isAdmin()) {
            return response()->json([
                'success' => false,
                'message' => 'Forbidden. Admin privileges are required.',
            ], 403);
        }

        $tokenName = $request->input('device_name', $adminOnly ? 'scaleverse-admin' : 'scaleverse-mobile');
        $token = $user->createToken($tokenName)->plainTextToken;

        $guestSession = $request->input('session_id') ?? $request->input('device_id') ?? $request->header('X-Device-Id');
        if ($guestSession) {
            app(RecommendationService::class)->mergeGuestInteractions((string) $guestSession, $user->id);
        }

        if ($user->isAdmin()) {
            ActivityLogger::log(
                admin: $user,
                action: 'admin_login',
                targetType: User::class,
                targetId: $user->id,
                description: "{$user->name} signed in to admin dashboard.",
                request: $request,
            );
        }

        return response()->json([
            'success' => true,
            'message' => 'Login successful.',
            'data' => [
                'user' => new UserResource($user),
                'token' => $token,
                'token_type' => 'Bearer',
            ],
        ]);
    }
}
