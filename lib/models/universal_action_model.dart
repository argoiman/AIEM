// Konfigurasi UniversalActionModal (README 11.3).
// Satu komponen form, tetapi field-nya mengikuti jenis aksi,
// sehingga setiap formulir tetap sesuai kebutuhan datanya.

enum UniversalRequestType {
  letterRequest,
  rabProposal,
  reimbursement,
  designRequest,
  divisionTaskRequest,
}

extension UniversalRequestTypeExtension on UniversalRequestType {
  String get label {
    switch (this) {
      case UniversalRequestType.letterRequest:
        return 'Permintaan Surat';
      case UniversalRequestType.rabProposal:
        return 'Usulan RAB';
      case UniversalRequestType.reimbursement:
        return 'Reimbursement';
      case UniversalRequestType.designRequest:
        return 'Request Desain';
      case UniversalRequestType.divisionTaskRequest:
        return 'Minta Bantuan Divisi';
    }
  }

  String get kicker {
    switch (this) {
      case UniversalRequestType.letterRequest:
        return 'SEKRETARIAT';
      case UniversalRequestType.rabProposal:
        return 'BENDAHARA';
      case UniversalRequestType.reimbursement:
        return 'BENDAHARA';
      case UniversalRequestType.designRequest:
        return 'PUBDOK';
      case UniversalRequestType.divisionTaskRequest:
        return 'ANTAR-DIVISI';
    }
  }

  String get flowNote {
    switch (this) {
      case UniversalRequestType.letterRequest:
        return 'Sekretaris menyusun draf, lalu Ketua Pelaksana menyetujui.';
      case UniversalRequestType.rabProposal:
        return 'Masuk antrean konsolidasi Bendahara. RAB final disetujui Ketua.';
      case UniversalRequestType.reimbursement:
        return 'Sesuai pos RAB → langsung ke Bendahara. Di luar RAB / melebihi pagu → persetujuan Koordinator Divisi dulu.';
      case UniversalRequestType.designRequest:
        return 'Masuk Creative Asset Tracker divisi Pubdok dengan status Antre.';
      case UniversalRequestType.divisionTaskRequest:
        return 'Berstatus Diminta sampai Koordinator divisi tujuan menerima atau menolak.';
    }
  }

  String get submitLabel {
    switch (this) {
      case UniversalRequestType.letterRequest:
        return 'Ajukan Surat';
      case UniversalRequestType.rabProposal:
        return 'Kirim Usulan';
      case UniversalRequestType.reimbursement:
        return 'Ajukan Reimbursement';
      case UniversalRequestType.designRequest:
        return 'Kirim Request';
      case UniversalRequestType.divisionTaskRequest:
        return 'Kirim Permintaan';
    }
  }

  List<ActionFieldSpec> get fields {
    switch (this) {
      case UniversalRequestType.letterRequest:
        return const [
          ActionFieldSpec('title', 'Perihal Surat', ActionFieldKind.text,
              hint: 'Contoh: Peminjaman Aula Gedung G'),
          ActionFieldSpec('recipient', 'Ditujukan Kepada', ActionFieldKind.text,
              hint: 'Contoh: Kepala Bagian Umum Fakultas'),
          ActionFieldSpec('date', 'Dibutuhkan Sebelum', ActionFieldKind.date),
          ActionFieldSpec('description', 'Isi / Keperluan', ActionFieldKind.multiline,
              hint: 'Jelaskan kebutuhan surat'),
        ];
      case UniversalRequestType.rabProposal:
        return const [
          ActionFieldSpec('title', 'Nama Pos Anggaran', ActionFieldKind.text,
              hint: 'Contoh: Sewa Sound System'),
          ActionFieldSpec('category', 'Kategori', ActionFieldKind.text,
              hint: 'Contoh: Peralatan, Konsumsi, Publikasi'),
          ActionFieldSpec('quantity', 'Jumlah', ActionFieldKind.number, hint: '1'),
          ActionFieldSpec('amount', 'Harga Satuan (Rp)', ActionFieldKind.money,
              hint: '250000'),
          ActionFieldSpec('description', 'Catatan / Alternatif Harga',
              ActionFieldKind.multiline,
              required: false, hint: 'Opsional'),
        ];
      case UniversalRequestType.reimbursement:
        return const [
          ActionFieldSpec('title', 'Nama Pengeluaran', ActionFieldKind.text,
              hint: 'Contoh: Baterai mikrofon cadangan'),
          ActionFieldSpec('budgetItem', 'Pos RAB Terkait', ActionFieldKind.budgetItem,
              required: false),
          ActionFieldSpec('amount', 'Nominal (Rp)', ActionFieldKind.money,
              hint: '85000'),
          ActionFieldSpec('date', 'Tanggal Transaksi', ActionFieldKind.date),
          ActionFieldSpec('description', 'Tujuan Pengeluaran', ActionFieldKind.multiline,
              hint: 'Untuk kebutuhan apa'),
          ActionFieldSpec('receipt', 'Foto Nota', ActionFieldKind.receipt),
        ];
      case UniversalRequestType.designRequest:
        return const [
          ActionFieldSpec('assetType', 'Jenis Materi', ActionFieldKind.assetType),
          ActionFieldSpec('title', 'Judul Kebutuhan', ActionFieldKind.text,
              hint: 'Contoh: Poster sesi materi utama'),
          ActionFieldSpec('date', 'Tenggat', ActionFieldKind.date),
          ActionFieldSpec('description', 'Brief / Kebutuhan', ActionFieldKind.multiline,
              hint: 'Ukuran, konten wajib, referensi gaya'),
        ];
      case UniversalRequestType.divisionTaskRequest:
        return const [
          ActionFieldSpec('targetDivision', 'Divisi Tujuan', ActionFieldKind.division),
          ActionFieldSpec('title', 'Tugas yang Diminta', ActionFieldKind.text,
              hint: 'Contoh: Siapkan dua mikrofon nirkabel'),
          ActionFieldSpec('date', 'Deadline', ActionFieldKind.date),
          ActionFieldSpec('description', 'Detail', ActionFieldKind.multiline,
              required: false, hint: 'Opsional'),
        ];
    }
  }
}

enum ActionFieldKind {
  text,
  multiline,
  number,
  money,
  date,
  division,
  assetType,
  budgetItem,
  receipt,
}

class ActionFieldSpec {
  final String key;
  final String label;
  final ActionFieldKind kind;
  final bool required;
  final String? hint;

  const ActionFieldSpec(
    this.key,
    this.label,
    this.kind, {
    this.required = true,
    this.hint,
  });
}
