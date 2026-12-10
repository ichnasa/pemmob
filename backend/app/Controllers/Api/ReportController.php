<?php

namespace App\Controllers\Api;

use App\Models\ReportModel;
use CodeIgniter\HTTP\ResponseInterface;

class ReportController extends BaseApiController
{
    private const ALLOWED_TYPES      = ['lost', 'found'];
    private const ALLOWED_CATEGORIES = ['identitas', 'elektronik', 'buku_dokumen', 'aksesoris', 'lainnya'];
    private const ALLOWED_STATUSES   = ['open', 'matched', 'claimed', 'closed'];

    public function index(): ResponseInterface
    {
        $model = new ReportModel();
        $builder = $model->select('reports.*, users.name AS reporter_name, users.phone AS reporter_phone')
            ->join('users', 'users.id = reports.user_id', 'left');

        $type     = $this->request->getGet('type');
        $category = $this->request->getGet('category');
        $status   = $this->request->getGet('status');
        $query    = trim((string) $this->request->getGet('q'));

        if ($type && in_array($type, self::ALLOWED_TYPES, true)) {
            $builder->where('reports.report_type', $type);
        }
        if ($category && in_array($category, self::ALLOWED_CATEGORIES, true)) {
            $builder->where('reports.category', $category);
        }
        if ($status && in_array($status, self::ALLOWED_STATUSES, true)) {
            $builder->where('reports.status', $status);
        }
        if ($query !== '') {
            $builder->groupStart()
                ->like('reports.title', $query)
                ->orLike('reports.description', $query)
                ->orLike('reports.location', $query)
                ->orLike('reports.extracted_nim', $query)
                ->orLike('reports.extracted_owner_name', $query)
                ->orLike('reports.keywords', $query)
                ->groupEnd();
        }

        $page    = max(1, (int) ($this->request->getGet('page') ?? 1));
        $perPage = min(50, max(1, (int) ($this->request->getGet('per_page') ?? 20)));
        $total   = $builder->countAllResults(false);
        $items   = $builder->orderBy('reports.created_at', 'DESC')
            ->limit($perPage, ($page - 1) * $perPage)
            ->findAll();

        return $this->respondSuccess($items, 'Daftar laporan berhasil diambil', 200, [
            'page'        => $page,
            'per_page'    => $perPage,
            'total'       => $total,
            'total_pages' => (int) ceil($total / $perPage),
        ]);
    }

    public function show(int $id): ResponseInterface
    {
        $model = new ReportModel();
        $report = $model->select('reports.*, users.name AS reporter_name, users.phone AS reporter_phone')
            ->join('users', 'users.id = reports.user_id', 'left')
            ->where('reports.id', $id)
            ->first();

        if (! $report) {
            return $this->respondError('Laporan tidak ditemukan', [], 404);
        }

        return $this->respondSuccess($report, 'Detail laporan berhasil diambil');
    }

    public function create(): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi. Silakan login terlebih dahulu.', [], 401);
        }

        $data = $this->getRequestData();
        $rules = [
            'report_type' => 'required|in_list[lost,found]',
            'title'       => 'required|min_length[3]|max_length[150]',
            'category'    => 'permit_empty|in_list[identitas,elektronik,buku_dokumen,aksesoris,lainnya]',
            'location'    => 'required|min_length[2]|max_length[150]',
            'event_date'  => 'permit_empty|max_length[30]',
        ];

        $validation = service('validation');
        $validation->setRules($rules);
        if (! $validation->run($data)) {
            return $this->respondError('Validasi laporan gagal', $validation->getErrors(), 400);
        }

        $imageUrl = $this->handleImageUpload();

        $reportModel = new ReportModel();
        $insertData = [
            'user_id'              => $user['id'],
            'report_type'          => $data['report_type'],
            'title'                => trim((string) $data['title']),
            'category'             => $data['category'] ?? 'lainnya',
            'description'          => $data['description'] ?? null,
            'location'             => trim((string) $data['location']),
            'event_date'           => ! empty($data['event_date']) ? $data['event_date'] : date('Y-m-d H:i:s'),
            'image_url'            => $imageUrl,
            'ocr_raw_text'         => $data['ocr_raw_text'] ?? null,
            'extracted_nim'        => ! empty($data['extracted_nim']) ? trim((string) $data['extracted_nim']) : null,
            'extracted_owner_name' => ! empty($data['extracted_owner_name']) ? trim((string) $data['extracted_owner_name']) : null,
            'keywords'             => ! empty($data['keywords']) ? strtolower(trim((string) $data['keywords'])) : null,
            'status'               => 'open',
        ];

        $reportId = $reportModel->insert($insertData);
        $created = $reportModel->find($reportId);
        $matches = $this->findMatchesForReport($created);

        if ($matches !== []) {
            $reportModel->update($reportId, ['status' => 'matched']);
            $created['status'] = 'matched';
        }
        $created['matched_candidates_count'] = count($matches);

        return $this->respondSuccess($created, 'Laporan berhasil dibuat', 201);
    }

    public function update(int $id): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi.', [], 401);
        }

        $reportModel = new ReportModel();
        $report = $reportModel->find($id);
        if (! $report) {
            return $this->respondError('Laporan tidak ditemukan', [], 404);
        }

        if ((int) $report['user_id'] !== (int) $user['id'] && $user['role'] !== 'admin') {
            return $this->respondError('Anda tidak memiliki izin mengubah laporan ini', [], 403);
        }

        $data = $this->getRequestData();
        $updateData = [];

        foreach (['title', 'category', 'description', 'location', 'event_date', 'status', 'extracted_nim', 'extracted_owner_name', 'keywords'] as $field) {
            if (array_key_exists($field, $data)) {
                $updateData[$field] = $data[$field];
            }
        }

        if (isset($updateData['status']) && ! in_array($updateData['status'], self::ALLOWED_STATUSES, true)) {
            return $this->respondError('Status tidak valid', ['status' => 'Status harus open, matched, claimed, atau closed'], 400);
        }

        if ($updateData === []) {
            return $this->respondError('Tidak ada data yang diperbarui', [], 400);
        }

        $reportModel->update($id, $updateData);

        return $this->respondSuccess($reportModel->find($id), 'Laporan berhasil diperbarui');
    }

    public function delete(int $id): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi.', [], 401);
        }

        $reportModel = new ReportModel();
        $report = $reportModel->find($id);
        if (! $report) {
            return $this->respondError('Laporan tidak ditemukan', [], 404);
        }

        if ((int) $report['user_id'] !== (int) $user['id'] && $user['role'] !== 'admin') {
            return $this->respondError('Anda tidak memiliki izin menghapus laporan ini', [], 403);
        }

        $reportModel->delete($id);

        return $this->respondSuccess(['id' => $id], 'Laporan berhasil dihapus');
    }

    public function matches(int $id): ResponseInterface
    {
        $reportModel = new ReportModel();
        $report = $reportModel->find($id);
        if (! $report) {
            return $this->respondError('Laporan tidak ditemukan', [], 404);
        }

        $matches = $this->findMatchesForReport($report);

        return $this->respondSuccess($matches, 'Kandidat kecocokan berhasil diambil');
    }

    /**
     * Dipanggil di background (WorkManager) untuk mengecek kecocokan laporan Lost milik user.
     */
    public function checkMatches(): ResponseInterface
    {
        $user = $this->getAuthenticatedUser();
        if (! $user) {
            return $this->respondError('Tidak terotorisasi.', [], 401);
        }

        $reportModel = new ReportModel();
        $myLostReports = $reportModel
            ->where('user_id', $user['id'])
            ->where('report_type', 'lost')
            ->whereIn('status', ['open', 'matched'])
            ->findAll();

        $notifications = [];
        foreach ($myLostReports as $lost) {
            $matches = $this->findMatchesForReport($lost);
            if ($matches !== []) {
                $notifications[] = [
                    'lost_report_id'    => $lost['id'],
                    'lost_title'        => $lost['title'],
                    'matches_count'     => count($matches),
                    'top_match'         => $matches[0],
                ];
            }
        }

        return $this->respondSuccess($notifications, 'Pengecekan kecocokan selesai');
    }

    /**
     * Menghitung skor kecocokan terhadap laporan berlawanan tipe berdasarkan hasil olahan ML Kit.
     */
    private function findMatchesForReport(array $report): array
    {
        $oppositeType = $report['report_type'] === 'lost' ? 'found' : 'lost';
        $reportModel = new ReportModel();
        $candidates = $reportModel
            ->select('reports.*, users.name AS reporter_name')
            ->join('users', 'users.id = reports.user_id', 'left')
            ->where('reports.report_type', $oppositeType)
            ->whereIn('reports.status', ['open', 'matched'])
            ->findAll();

        $nim      = strtolower(trim((string) ($report['extracted_nim'] ?? '')));
        $owner    = strtolower(trim((string) ($report['extracted_owner_name'] ?? '')));
        $keywords = $this->parseKeywords((string) ($report['keywords'] ?? '') . ',' . (string) ($report['title'] ?? ''));

        $matched = [];
        foreach ($candidates as $candidate) {
            $score = 0;
            $candNim   = strtolower(trim((string) ($candidate['extracted_nim'] ?? '')));
            $candOwner = strtolower(trim((string) ($candidate['extracted_owner_name'] ?? '')));
            $candText  = strtolower(
                trim((string) ($candidate['keywords'] ?? '')) . ' ' .
                trim((string) ($candidate['title'] ?? '')) . ' ' .
                $candOwner
            );

            if ($nim !== '' && $candNim !== '' && $nim === $candNim) {
                $score += 100;
            }
            if ($owner !== '' && $candOwner !== '' && (str_contains($candOwner, $owner) || str_contains($owner, $candOwner))) {
                $score += 50;
            }
            foreach ($keywords as $kw) {
                if (str_contains($candText, $kw)) {
                    $score += 10;
                }
            }

            if ($score > 0) {
                $candidate['match_score'] = $score;
                $matched[] = $candidate;
            }
        }

        usort($matched, static fn (array $a, array $b): int => $b['match_score'] <=> $a['match_score']);

        return $matched;
    }

    private function parseKeywords(string $raw): array
    {
        $parts = preg_split('/[\s,]+/', strtolower($raw)) ?: [];
        $unique = [];
        foreach ($parts as $p) {
            $clean = trim($p);
            if (strlen($clean) >= 3) {
                $unique[$clean] = true;
            }
        }
        return array_keys($unique);
    }

    private function handleImageUpload(): ?string
    {
        $file = $this->request->getFile('image');
        if (! $file || ! $file->isValid() || $file->hasMoved()) {
            return null;
        }

        $uploadDir = FCPATH . 'uploads/reports';
        if (! is_dir($uploadDir)) {
            mkdir($uploadDir, 0775, true);
        }

        $newName = $file->getRandomName();
        $file->move($uploadDir, $newName);

        return 'uploads/reports/' . $newName;
    }
}
