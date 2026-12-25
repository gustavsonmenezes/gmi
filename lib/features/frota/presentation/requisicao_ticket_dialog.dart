import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/gmi_theme.dart';
import '../domain/requisicao_abastecimento.dart';

class RequisicaoTicketDialog extends StatelessWidget {
  const RequisicaoTicketDialog({
    super.key,
    required this.requisicao,
  });

  final RequisicaoAbastecimento requisicao;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    final pinFormatted = requisicao.pinCodigo.length == 6
        ? '${requisicao.pinCodigo.substring(0, 3)} - ${requisicao.pinCodigo.substring(3)}'
        : requisicao.pinCodigo;

    final qrUrl = 'https://gmi-gestaomunicipal.web.app/validar?pin=${requisicao.pinCodigo}';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: theme.cardColor,
      contentPadding: const EdgeInsets.all(20),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Header Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: GmiColors.success.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: GmiColors.success),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified, color: GmiColors.success, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REQUISIÇÃO DIGITAL DE ABASTECIMENTO',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: GmiColors.success,
                          ),
                        ),
                        Text(
                          'Apresente na bomba ou no balcão do posto conveniado',
                          style: TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // QR Code em Destaque
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: QrImageView(
                  data: qrUrl,
                  version: QrVersions.auto,
                  size: 170.0,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // PIN Código de 6 Dígitos em Destaque
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              decoration: BoxDecoration(
                color: GmiColors.primaryBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: GmiColors.primaryBlue),
              ),
              child: Column(
                children: [
                  const Text(
                    'CÓDIGO PIN DO ABASTECIMENTO',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: GmiColors.primaryBlue),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'PIN $pinFormatted',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      color: GmiColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Dados do Veículo e Motorista
            _buildInfoRow('Placa / Veículo:', '${requisicao.veiculoPlaca} — ${requisicao.veiculoModelo}'),
            const SizedBox(height: 6),
            _buildInfoRow('Motorista:', '${requisicao.motoristaNome} (${requisicao.motoristaCpf})'),
            const SizedBox(height: 6),
            _buildInfoRow('Combustível / Cota:', '${requisicao.combustivelTipo} (Até ${requisicao.cotaMaximaLitros.toStringAsFixed(0)} L)'),
            const SizedBox(height: 6),
            _buildInfoRow('Validade:', dateFormat.format(requisicao.validadeData)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
