<?php

namespace App\Controllers\Api;

use App\Models\UserModel;
use CodeIgniter\HTTP\ResponseInterface;

class AuthController extends BaseApiController
{
    public function register(): ResponseInterface
    {
        $data = $this->getRequestData();
        $rules = [
            'name'     => 'required|min_length[2]|max_length[100]',
            'email'    => 'required|valid_email|is_unique[users.email]',
            'password' => 'required|min_length[6]',
            'nim'      => 'permit_empty|max_length[30]|is_unique[users.nim]',
            'phone'    => 'permit_empty|max_length[20]',
        ];

        $validation = service('validation');
        $validation->setRules($rules);
        if (! $validation->run($data)) {
            return $this->respondError('Validasi registrasi gagal', $validation->getErrors(), 400);
        }

        $token = bin2hex(random_bytes(32));
        $userModel = new UserModel();
        $userId = $userModel->insert([
            'nim'           => ! empty($data['nim']) ? trim((string) $data['nim']) : null,
            'name'          => trim((string) $data['name']),
            'email'         => strtolower(trim((string) $data['email'])),
            'password_hash' => password_hash((string) $data['password'], PASSWORD_DEFAULT),
            'phone'         => ! empty($data['phone']) ? trim((string) $data['phone']) : null,
            'role'          => 'mahasiswa',
            'api_token'     => $token,
        ]);

        $user = $userModel->find($userId);

        return $this->respondSuccess([
            'token' => $token,
            'user'  => $this->sanitizeUser($user),
        ], 'Registrasi berhasil', 201);
    }

    public function login(): ResponseInterface
    {
        $data = $this->getRequestData();
        $email = strtolower(trim((string) ($data['email'] ?? '')));
        $password = (string) ($data['password'] ?? '');

        if ($email === '' || $password === '') {
            return $this->respondError('Email dan password wajib diisi', [
                'email'    => $email === '' ? 'Email wajib diisi' : '',
                'password' => $password === '' ? 'Password wajib diisi' : '',
            ], 400);
        }

        $userModel = new UserModel();
        $user = $userModel->where('email', $email)->first();

        if (! $user || ! password_verify($password, $user['password_hash'])) {
            return $this->respondError('Email atau password salah', [], 401);
        }

        $token = bin2hex(random_bytes(32));
        $userModel->update($user['id'], ['api_token' => $token]);

        return $this->respondSuccess([
            'token' => $token,
            'user'  => $this->sanitizeUser($user),
        ], 'Login berhasil');
    }

    public function me(): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi. Silakan login terlebih dahulu.', [], 401);
        }

        return $this->respondSuccess($this->sanitizeUser($user), 'Profil berhasil diambil');
    }
}
