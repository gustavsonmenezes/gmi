import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../features/despesas/domain/despesa.dart';
import '../../features/frota/domain/abastecimento.dart';
import '../../features/licitacoes/domain/licitacao.dart';

class GmiDocumentPdfGenerator {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );
  static final _dateFormat = DateFormat('dd/MM/yyyy');

  /// Gera e abre a janela de impressão da Ordem de Empenho Oficial em PDF A4
  static Future<void> generateAndPrintEmpenhoPdf({
    required Despesa despesa,
    String municipioNome = 'PREFEITURA MUNICIPAL DE PALMARES / SAAE',
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header Timbrado Oficial
              _buildHeader(
                title: 'ORDEM DE EMPENHO / NOTA FISCAL',
                documentNumber: despesa.numeroEmpenho,
                municipioNome: municipioNome,
              ),
              pw.SizedBox(height: 16),

              // Bloco 1: Dados do Órgão e Credor
              _buildSectionHeader('1. IDENTIFICAÇÃO DO ÓRGÃO E CREDOR'),
              pw.SizedBox(height: 8),
              _buildTable([
                ['Entidade / Órgão:', despesa.entidadeNome],
                ['Credor / Fornecedor:', despesa.fornecedorNome],
                ['CNPJ / CPF do Credor:', despesa.fornecedorCnpjCpf],
                ['Centro de Custo / Gestora:', despesa.centroDeCusto],
              ]),
              pw.SizedBox(height: 14),

              // Bloco 2: Classificação Orçamentária
              _buildSectionHeader('2. CLASSIFICAÇÃO ORÇAMENTÁRIA & STATUS'),
              pw.SizedBox(height: 8),
              _buildTable([
                ['Elemento de Despesa:', despesa.elementoDespesa],
                ['Tipo de Empenho:', despesa.categoria],
                ['Status da Despesa:', despesa.status],
                ['Processo Licitatório:', despesa.licitacaoNumeroProcesso.isNotEmpty ? despesa.licitacaoNumeroProcesso : 'Nenhum (Dispensa / Inexigibilidade)'],
              ]),
              pw.SizedBox(height: 14),

              // Bloco 3: Execução Financeira
              _buildSectionHeader('3. EXECUÇÃO FINANCEIRA DO EMPENHO'),
              pw.SizedBox(height: 8),
              _buildTable([
                ['Valor Empenhado:', _currencyFormat.format(despesa.valorEmpenhado)],
                ['Valor Liquidado:', _currencyFormat.format(despesa.valorLiquidado)],
                ['Valor Pago:', _currencyFormat.format(despesa.valorPago)],
                ['Saldo a Pagar:', _currencyFormat.format(despesa.saldoAPagar)],
                ['Data de Emissão:', despesa.dataEmissao != null ? _dateFormat.format(despesa.dataEmissao!) : 'Não informada'],
              ]),
              pw.SizedBox(height: 14),

              // Bloco 4: Histórico
              _buildSectionHeader('4. HISTÓRICO / OBJETO DA DESPESA'),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  despesa.descricaoHist.isNotEmpty ? despesa.descricaoHist : 'Histórico não detalhado.',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
              pw.Spacer(),

              // Rodapé com Assinaturas
              _buildSignatures([
                'Ordenador de Despesas',
                'Secretário / Gestor Municipal',
                'Credor / Recebedor',
              ]),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Ordem_Empenho_${despesa.numeroEmpenho}.pdf',
    );
  }

  /// Gera o Extrato do Processo Licitatório em PDF A4
  static Future<void> generateAndPrintLicitacaoPdf({
    required Licitacao licitacao,
    String municipioNome = 'PREFEITURA MUNICIPAL DE PALMARES / SAAE',
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeader(
                title: 'EXTRATO DO PROCESSO LICITATÓRIO',
                documentNumber: licitacao.numeroProcesso,
                municipioNome: municipioNome,
              ),
              pw.SizedBox(height: 16),

              _buildSectionHeader('1. DADOS DO PROCESSO LICITATÓRIO'),
              pw.SizedBox(height: 8),
              _buildTable([
                ['Entidade Licitante:', licitacao.entidadeNome],
                ['Nº do Processo:', '${licitacao.numeroProcesso} (${licitacao.ano})'],
                ['Modalidade de Compra:', licitacao.modalidade],
                ['Status do Processo:', licitacao.status],
              ]),
              pw.SizedBox(height: 14),

              _buildSectionHeader('2. FORNECEDOR HOMOLOGADO & CONTRATO'),
              pw.SizedBox(height: 8),
              _buildTable([
                ['Fornecedor Vencedor:', licitacao.fornecedorNome],
                ['CNPJ do Fornecedor:', licitacao.fornecedorCnpj],
                ['Nº do Contrato Vinculado:', licitacao.numeroContrato],
                ['Valor Estimado:', _currencyFormat.format(licitacao.valorEstimado)],
                ['Valor Homologado:', _currencyFormat.format(licitacao.valorHomologado)],
                ['Data de Abertura:', licitacao.dataAbertura != null ? _dateFormat.format(licitacao.dataAbertura!) : 'Não informada'],
                ['Data de Homologação:', licitacao.dataHomologacao != null ? _dateFormat.format(licitacao.dataHomologacao!) : 'Não informada'],
              ]),
              pw.SizedBox(height: 14),

              _buildSectionHeader('3. OBJETO LICITADO'),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  licitacao.objeto,
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
              pw.Spacer(),

              _buildSignatures([
                'Presidente da Comissão de Licitação',
                'Prefeito / Autoridade Homologadora',
                'Representante da Empresa',
              ]),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Licitacao_${licitacao.numeroProcesso.replaceAll('/', '_')}.pdf',
    );
  }

  /// Gera a Ordem de Abastecimento de Frota / SAAE em PDF A4
  static Future<void> generateAndPrintAbastecimentoPdf({
    required Abastecimento abastecimento,
    String municipioNome = 'PREFEITURA MUNICIPAL DE PALMARES / SAAE',
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeader(
                title: 'ORDEM DE ABASTECIMENTO DE FROTA / SAAE',
                documentNumber: abastecimento.veiculoPlaca,
                municipioNome: municipioNome,
              ),
              pw.SizedBox(height: 16),

              _buildSectionHeader('1. DADOS DO VEÍCULO & CONDUTOR'),
              pw.SizedBox(height: 8),
              _buildTable([
                ['Placa do Veículo:', abastecimento.veiculoPlaca],
                ['Modelo / Fabricante:', abastecimento.veiculoModelo],
                ['Motorista / Condutor:', abastecimento.motoristaNome],
                ['CPF do Motorista:', abastecimento.motoristaCpf],
              ]),
              pw.SizedBox(height: 14),

              _buildSectionHeader('2. DADOS DO ABASTECIMENTO & MEDIÇÃO'),
              pw.SizedBox(height: 8),
              _buildTable([
                ['Posto Conveniado:', abastecimento.postoNome],
                ['CNPJ do Posto:', abastecimento.postoCnpj],
                ['Tipo de Combustível:', abastecimento.combustivelTipo],
                ['Litros Colocados:', '${abastecimento.litros.toStringAsFixed(2)} Litros'],
                ['Valor por Litro:', _currencyFormat.format(abastecimento.valorLitro)],
                ['Valor Total R\$:', _currencyFormat.format(abastecimento.valorTotal)],
                ['Quilometragem Anterior:', '${abastecimento.kmAnterior.toStringAsFixed(1)} KM'],
                ['Quilometragem Atual:', '${abastecimento.kmAtual.toStringAsFixed(1)} KM'],
                ['Média Calculada:', '${abastecimento.mediaKmLiter.toStringAsFixed(2)} KM/L'],
                ['Data do Abastecimento:', abastecimento.dataAbastecimento != null ? _dateFormat.format(abastecimento.dataAbastecimento!) : 'Não informada'],
              ]),
              pw.Spacer(),

              _buildSignatures([
                'Condutor do Veículo',
                'Frentista / Posto Conveniado',
                'Fiscal do Contrato de Frota',
              ]),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Abastecimento_${abastecimento.veiculoPlaca}.pdf',
    );
  }

  // --- Helpers Visuais para o PDF ---

  static pw.Widget _buildHeader({
    required String title,
    required String documentNumber,
    required String municipioNome,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blue900, width: 2),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                municipioNome,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'SISTEMA INTEGRADO DE GESTÃO MUNICIPAL (GMI)',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Nº $documentNumber',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.red900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildSectionHeader(String title) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: const pw.BoxDecoration(
        color: PdfColors.blue900,
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  static pw.Widget _buildTable(List<List<String>> data) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
      children: data.map((row) {
        return pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                row[0],
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                row[1],
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  static pw.Widget _buildSignatures(List<String> roles) {
    return pw.Column(
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          children: roles.map((role) {
            return pw.Column(
              children: [
                pw.Container(
                  width: 150,
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(top: pw.BorderSide(color: PdfColors.black, width: 1)),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  role,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
            );
          }).toList(),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Documento impresso e autenticado eletronicamente via Plataforma GMI em ${DateFormat("dd/MM/yyyy 'às' HH:mm").format(DateTime.now())}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ],
    );
  }
}
