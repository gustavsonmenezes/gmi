import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/cnd_regularidade.dart';
import '../theme/gmi_theme.dart';

class CndRegularidadeWidget extends StatelessWidget {
  const CndRegularidadeWidget({
    super.key,
    required this.cndData,
    required this.onChanged,
  });

  final CndRegularidade cndData;
  final ValueChanged<CndRegularidade> onChanged;

  Future<void> _pickDate(
    BuildContext context,
    DateTime? currentDate,
    ValueChanged<DateTime> onSelected,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDate ?? DateTime.now().add(const Duration(days: 90)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Selecione a Data de Validade da Certidão',
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;
    final dateFormat = DateFormat('dd/MM/yyyy');
    final isRegular = cndData.isTotalmenteRegular;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRegular ? GmiColors.success : GmiColors.danger,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner de Status da Regularidade
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isRegular
                  ? GmiColors.success.withValues(alpha: 0.12)
                  : GmiColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  isRegular ? Icons.verified_user_outlined : Icons.gpp_bad_outlined,
                  color: isRegular ? GmiColors.success : GmiColors.danger,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRegular
                            ? 'CREDOR 100% REGULAR — LIBERADO PARA PAGAMENTO (LEI 14.133/2021)'
                            : 'BLOQUEADO PARA PAGAMENTO — CONSTA CERTIDÃO VENCIDA OU AUSENTE',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isRegular ? GmiColors.success : GmiColors.danger,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isRegular
                            ? 'Todas as 4 certidões públicas obrigatórias estão válidas e em dia.'
                            : 'Regularize as certidões com data vencida para autorizar a liquidação.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // As 4 Certidões
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildCndBadge(
                context: context,
                borderColor: borderColor,
                dateFormat: dateFormat,
                title: '1. CND Federal / Dívida União',
                icon: Icons.account_balance_outlined,
                validityDate: cndData.cndFederalValidade,
                isValid: cndData.isFederalValida,
                onTap: () => _pickDate(
                  context,
                  cndData.cndFederalValidade,
                  (d) => onChanged(
                    CndRegularidade(
                      cndFederalValidade: d,
                      cndFgtsValidade: cndData.cndFgtsValidade,
                      cndtTrabalhistaValidade: cndData.cndtTrabalhistaValidade,
                      cndEstadualMunicipalValidade: cndData.cndEstadualMunicipalValidade,
                    ),
                  ),
                ),
              ),
              _buildCndBadge(
                context: context,
                borderColor: borderColor,
                dateFormat: dateFormat,
                title: '2. CRF do FGTS (Caixa)',
                icon: Icons.account_balance_wallet_outlined,
                validityDate: cndData.cndFgtsValidade,
                isValid: cndData.isFgtsValido,
                onTap: () => _pickDate(
                  context,
                  cndData.cndFgtsValidade,
                  (d) => onChanged(
                    CndRegularidade(
                      cndFederalValidade: cndData.cndFederalValidade,
                      cndFgtsValidade: d,
                      cndtTrabalhistaValidade: cndData.cndtTrabalhistaValidade,
                      cndEstadualMunicipalValidade: cndData.cndEstadualMunicipalValidade,
                    ),
                  ),
                ),
              ),
              _buildCndBadge(
                context: context,
                borderColor: borderColor,
                dateFormat: dateFormat,
                title: '3. CNDT Trabalhista (TST)',
                icon: Icons.gavel_outlined,
                validityDate: cndData.cndtTrabalhistaValidade,
                isValid: cndData.isTrabalhistaValida,
                onTap: () => _pickDate(
                  context,
                  cndData.cndtTrabalhistaValidade,
                  (d) => onChanged(
                    CndRegularidade(
                      cndFederalValidade: cndData.cndFederalValidade,
                      cndFgtsValidade: cndData.cndFgtsValidade,
                      cndtTrabalhistaValidade: d,
                      cndEstadualMunicipalValidade: cndData.cndEstadualMunicipalValidade,
                    ),
                  ),
                ),
              ),
              _buildCndBadge(
                context: context,
                borderColor: borderColor,
                dateFormat: dateFormat,
                title: '4. CND Estadual & Municipal',
                icon: Icons.domain_outlined,
                validityDate: cndData.cndEstadualMunicipalValidade,
                isValid: cndData.isEstadualValida,
                onTap: () => _pickDate(
                  context,
                  cndData.cndEstadualMunicipalValidade,
                  (d) => onChanged(
                    CndRegularidade(
                      cndFederalValidade: cndData.cndFederalValidade,
                      cndFgtsValidade: cndData.cndFgtsValidade,
                      cndtTrabalhistaValidade: cndData.cndtTrabalhistaValidade,
                      cndEstadualMunicipalValidade: d,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCndBadge({
    required BuildContext context,
    required Color borderColor,
    required DateFormat dateFormat,
    required String title,
    required IconData icon,
    required DateTime? validityDate,
    required bool isValid,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 180,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isValid ? GmiColors.success : GmiColors.danger,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: isValid ? GmiColors.success : GmiColors.danger),
                  const Spacer(),
                  Icon(
                    isValid ? Icons.check_circle : Icons.cancel,
                    size: 16,
                    color: isValid ? GmiColors.success : GmiColors.danger,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                validityDate != null
                    ? 'Validade: ${dateFormat.format(validityDate)}'
                    : 'Clique para definir',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: isValid ? GmiColors.success : GmiColors.danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
