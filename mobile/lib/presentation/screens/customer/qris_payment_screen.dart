import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/web_file_helper.dart';
import '../../widgets/payment_proof_viewer.dart';
import '../../widgets/studio_artwork_box.dart';
import 'order_history_screen.dart';

class QrisPaymentScreen extends StatefulWidget {
  final AppServices services;
  final int referenceId;
  final String referenceNumber;
  final double amount;
  final bool isRental;
  final String initialPaymentStatus;

  const QrisPaymentScreen({
    super.key,
    required this.services,
    required this.referenceId,
    required this.referenceNumber,
    required this.amount,
    this.isRental = false,
    this.initialPaymentStatus = 'pending',
  });

  @override
  State<QrisPaymentScreen> createState() => _QrisPaymentScreenState();
}

class _QrisPaymentScreenState extends State<QrisPaymentScreen> {
  final _refCtrl = TextEditingController();
  bool _isSubmitting = false;
  bool _pickingImage = false;
  String? _proofImageDataUrl;
  late String _paymentStatus;

  String _merchantName = 'NSF TOURNAMENT, GAMING';
  String _nmid = 'ID1025434891731';
  String _qrisImageUrl = '/images/scaleverse/qris_merchant.jpg';

  @override
  void initState() {
    super.initState();
    _paymentStatus = widget.initialPaymentStatus;
    _loadQrisConfig();
  }

  @override
  void dispose() {
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadQrisConfig() async {
    try {
      final res = await widget.services.apiClient.get('/payment/qris');
      final data = res['data'] as Map<String, dynamic>?;
      if (data != null && mounted) {
        setState(() {
          _merchantName = (data['merchant_name'] as String?) ?? _merchantName;
          _nmid = (data['nmid'] as String?) ?? _nmid;
          _qrisImageUrl = (data['image_url'] as String?) ?? _qrisImageUrl;
        });
      }
    } catch (_) {}
  }

  Future<void> _copyAmount() async {
    final raw = widget.amount.round().toString();
    await Clipboard.setData(ClipboardData(text: raw));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Nominal $raw berhasil disalin.')),
    );
  }

  Future<void> _pickProofImage() async {
    setState(() => _pickingImage = true);
    try {
      final dataUrl = await WebFileHelper.pickCompressedImageDataUrl();
      if (!mounted) return;
      if (dataUrl != null) {
        setState(() => _proofImageDataUrl = dataUrl);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membaca file gambar yang dipilih.')),
      );
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  Future<void> _confirmPayment() async {
    setState(() => _isSubmitting = true);
    try {
      final ref = _refCtrl.text.trim();
      if (widget.isRental) {
        final updated = await widget.services.rentalRepository.confirmRentalPayment(
          widget.referenceId,
          reference: ref,
          proofImage: _proofImageDataUrl,
        );
        _paymentStatus = updated.paymentStatus;
      } else {
        final updated = await widget.services.orderRepository.confirmOrderPayment(
          widget.referenceId,
          reference: ref,
          proofImage: _proofImageDataUrl,
        );
        _paymentStatus = updated.paymentStatus;
      }
      widget.services.refreshNotifications();
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text('Konfirmasi pembayaran terkirim. Menunggu verifikasi admin.'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengirim konfirmasi pembayaran.')),
      );
    }
  }

  Future<void> _sendWhatsappProof() async {
    final typeLabel = widget.isRental ? 'Rental Booking' : 'Order';
    final ref = _refCtrl.text.trim();
    final msg = 'Halo ScaleVerse Studio, saya sudah melakukan pembayaran QRIS untuk $typeLabel #${widget.referenceNumber} sebesar ${formatRupiah(widget.amount)}'
        '${ref.isNotEmpty ? ' (Ref/Pengirim: $ref)' : ''}. Berikut bukti pembayarannya:';
    await launchUrl(AppConfig.whatsappUri(customMessage: msg), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 820;
    final pad = Responsive.pageHorizontalPadding(width);
    final isConfirmed = _paymentStatus == 'awaiting_verification' || _paymentStatus == 'paid';

    final qrisCard = Card(
      child: Padding(
        padding: EdgeInsets.all(width < 430 ? 14 : 20),
        child: Column(
          children: [
            const Text(
              'Scan QRIS untuk Membayar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '$_merchantName • NMID: $_nmid',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320, maxHeight: 430),
                child: StudioArtworkBox(
                  imageUrl: _qrisImageUrl,
                  fit: BoxFit.contain,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Mendukung GoPay, OVO, DANA, ShopeePay, BCA, Mandiri, BNI, BRI & semua aplikasi QRIS.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );

    final actionCard = Card(
      child: Padding(
        padding: EdgeInsets.all(width < 430 ? 14 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isRental ? 'Rental Booking #${widget.referenceNumber}' : 'Order #${widget.referenceNumber}',
              style: const TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 8),
            const Text('Total Tagihan', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  formatRupiah(widget.amount),
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 26, fontWeight: FontWeight.w900),
                ),
                OutlinedButton.icon(
                  onPressed: _copyAmount,
                  icon: const Icon(Icons.copy, size: 15),
                  label: const Text('Salin Nominal', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
              ],
            ),
            const Divider(height: 28, color: AppColors.borderSubtle),
            if (isConfirmed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: (_paymentStatus == 'paid' ? AppColors.success : AppColors.warning).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _paymentStatus == 'paid' ? AppColors.success : AppColors.warning,
                  ),
                ),
                child: Text(
                  _paymentStatus == 'paid'
                      ? 'Pembayaran sudah diverifikasi LUNAS oleh admin.'
                      : 'Konfirmasi pembayaran sudah dikirim. Admin akan segera memverifikasi transaksi Anda.',
                  style: TextStyle(
                    color: _paymentStatus == 'paid' ? AppColors.success : AppColors.warning,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            const Text(
              'Langkah Pembayaran:',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 6),
            const Text(
              '1. Buka aplikasi e-wallet atau mobile banking Anda.\n'
              '2. Scan kode QRIS di samping/atas.\n'
              '3. Masukkan nominal tepat sesuai total tagihan.\n'
              '4. Setelah berhasil, isi nama pengirim/referensi lalu tekan tombol konfirmasi.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5, height: 1.55),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Pengirim / No. Referensi QRIS (opsional)',
                hintText: 'Contoh: Budi / GoPay 1234',
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.receipt_outlined, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Foto / Screenshot Bukti Transfer (Opsional)',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (_proofImageDataUrl != null)
                        TextButton(
                          onPressed: () => setState(() => _proofImageDataUrl = null),
                          child: const Text('Hapus', style: TextStyle(fontSize: 12, color: AppColors.primaryAccent)),
                        ),
                    ],
                  ),
                  if (_proofImageDataUrl != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Builder(
                          builder: (_) {
                            final bytes = decodeDataImageBytes(_proofImageDataUrl);
                            if (bytes == null) return const SizedBox.shrink();
                            return GestureDetector(
                              onTap: () => showPaymentProofDialog(
                                context,
                                dataUrl: _proofImageDataUrl,
                                title: 'Pratinjau Bukti Pembayaran',
                                reference: _refCtrl.text.trim(),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.memory(bytes, width: 64, height: 64, fit: BoxFit.cover),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Foto bukti siap dikirim & dikompresi otomatis.',
                            style: TextStyle(fontSize: 12, color: AppColors.success),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(top: 4, bottom: 8),
                      child: Text(
                        'Unggah screenshot QRIS untuk mempercepat verifikasi admin.',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: (_isSubmitting || _pickingImage || _paymentStatus == 'paid')
                        ? null
                        : _pickProofImage,
                    icon: const Icon(Icons.upload_file_outlined, size: 16),
                    label: Text(
                      _pickingImage
                          ? 'Memproses Gambar...'
                          : _proofImageDataUrl == null
                              ? 'Unggah Foto Bukti Transfer'
                              : 'Ganti Foto Bukti',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 40),
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: (_isSubmitting || _paymentStatus == 'paid') ? null : _confirmPayment,
              icon: const Icon(Icons.check_circle_outline, size: 18),
              label: Text(
                _isSubmitting
                    ? 'Mengirim Konfirmasi...'
                    : _paymentStatus == 'paid'
                        ? 'Pembayaran Terverifikasi'
                        : 'Saya Sudah Bayar (Konfirmasi)',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _sendWhatsappProof,
              icon: const Icon(Icons.chat_bubble_outline, size: 17, color: Color(0xFF16A34A)),
              label: const Text('Kirim Bukti Transfer via WhatsApp'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 46),
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.borderSubtle),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (isConfirmed && !widget.isRental) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => OrderHistoryScreen(services: widget.services),
                    ),
                  );
                },
                icon: const Icon(Icons.receipt_long_outlined, size: 17),
                label: const Text('Lihat Riwayat Pesanan'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  foregroundColor: AppColors.primaryAccent,
                  side: const BorderSide(color: AppColors.primaryAccent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran QRIS')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: pad, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: qrisCard),
                        const SizedBox(width: 24),
                        Expanded(flex: 6, child: actionCard),
                      ],
                    )
                  : Column(
                      children: [
                        qrisCard,
                        const SizedBox(height: 16),
                        actionCard,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
