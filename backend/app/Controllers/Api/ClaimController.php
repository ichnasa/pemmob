<?php

namespace App\Controllers\Api;

use App\Models\ClaimModel;
use App\Models\ReportModel;
use CodeIgniter\HTTP\ResponseInterface;

class ClaimController extends BaseApiController
{
    public function index(int $reportId): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi.', [], 401);
        }

        $reportModel = new ReportModel();
        $report = $reportModel->find($reportId);
        if (! $report) {
            return $this->respondError('Laporan tidak ditemukan', [], 404);
        }

        if ((int) $report['user_id'] !== (int) $user['id'] && $user['role'] !== 'admin') {
            return $this->respondError('Anda tidak memiliki izin melihat daftar klaim laporan ini', [], 403);
        }

        $claimModel = new ClaimModel();
        $claims = $claimModel->select('claims.*, users.name AS claimer_name, users.nim AS claimer_nim, users.phone AS claimer_phone')
            ->join('users', 'users.id = claims.claimer_id', 'left')
            ->where('claims.report_id', $reportId)
            ->orderBy('claims.created_at', 'DESC')
            ->findAll();

        return $this->respondSuccess($claims, 'Daftar klaim berhasil diambil');
    }

    public function create(int $reportId): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi.', [], 401);
        }

        $reportModel = new ReportModel();
        $report = $reportModel->find($reportId);
        if (! $report) {
            return $this->respondError('Laporan tidak ditemukan', [], 404);
        }

        $data = $this->getRequestData();
        $proof = trim((string) ($data['proof_description'] ?? ''));
        if (strlen($proof) < 5) {
            return $this->respondError('Validasi klaim gagal', [
                'proof_description' => 'Deskripsi bukti kepemilikan minimal 5 karakter',
            ], 400);
        }

        $claimModel = new ClaimModel();
        $claimId = $claimModel->insert([
            'report_id'         => $reportId,
            'claimer_id'        => $user['id'],
            'proof_description' => $proof,
            'status'            => 'pending',
        ]);

        return $this->respondSuccess($claimModel->find($claimId), 'Pengajuan klaim berhasil dikirim', 201);
    }

    public function update(int $claimId): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi.', [], 401);
        }

        $claimModel = new ClaimModel();
        $claim = $claimModel->find($claimId);
        if (! $claim) {
            return $this->respondError('Data klaim tidak ditemukan', [], 404);
        }

        $reportModel = new ReportModel();
        $report = $reportModel->find($claim['report_id']);
        if (! $report) {
            return $this->respondError('Laporan terkait tidak ditemukan', [], 404);
        }

        if ((int) $report['user_id'] !== (int) $user['id'] && $user['role'] !== 'admin') {
            return $this->respondError('Anda tidak memiliki izin memverifikasi klaim ini', [], 403);
        }

        $data = $this->getRequestData();
        $status = (string) ($data['status'] ?? '');
        if (! in_array($status, ['approved', 'rejected'], true)) {
            return $this->respondError('Status klaim harus approved atau rejected', ['status' => 'Status tidak valid'], 400);
        }

        $claimModel->update($claimId, [
            'status'      => $status,
            'verified_by' => $user['id'],
        ]);

        if ($status === 'approved') {
            $reportModel->update($report['id'], ['status' => 'claimed']);
        }

        return $this->respondSuccess($claimModel->find($claimId), 'Status klaim berhasil diperbarui');
    }
}
