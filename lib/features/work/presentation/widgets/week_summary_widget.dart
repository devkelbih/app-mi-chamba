import 'package:flutter/material.dart';
import 'package:mi_semana/features/work/domain/entities/constants/months_constants.dart';
import 'package:mi_semana/features/work/domain/entities/resumen_semana.dart';
import 'package:mi_semana/features/work/domain/repositories/trabajo_repositorio.dart';
import 'package:mi_semana/features/work/domain/usecases/marcar_negocio_semana_como_pagado.dart';
import 'package:mi_semana/features/work/domain/usecases/marcar_semana_como_pagada.dart';
import 'package:mi_semana/features/work/domain/usecases/obtener_detalle_semanal.dart';
import 'package:mi_semana/features/work/domain/usecases/verificar_semana_pagada.dart';
import 'package:mi_semana/features/work/presentation/constants/calendar_ui_constants.dart';
import 'package:mi_semana/features/work/presentation/model/week_visual_model.dart';
import 'package:mi_semana/features/work/presentation/screens/weekly_detail_screen.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/weekly_detail_viewmodel.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/weekly_summary_viewmodel.dart';
import 'package:provider/provider.dart';

class WeekSummaryWidget extends StatelessWidget {
  final List<WeekVisualModel> weeks;
  final WeeklySummaryViewmodel viewModel;
  final VoidCallback onWeekUpdated;

  const WeekSummaryWidget({
    super.key,
    required this.weeks,
    required this.viewModel,
    required this.onWeekUpdated,
  });

  String _formatearMoneda(double cantidad) {
    return 'S/ ${cantidad.toStringAsFixed(2)}';
  }

  bool _esMismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildPaymentStatusChip(ResumenSemana resumen) {
    final bool esParcial =
        !resumen.estaPagada &&
        resumen.totalCobrado > 0 &&
        resumen.totalPendiente > 0;

    final Color paymentColor = resumen.estaPagada
        ? CalendarUiConstants.paidColor
        : (esParcial ? Colors.orange : Colors.red);

    final String text = resumen.estaPagada
        ? 'Pagada'
        : (esParcial ? 'Parcial' : 'Pendiente');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          resumen.estaPagada
              ? Icons.payments_rounded
              : (esParcial
                  ? Icons.hourglass_top_rounded
                  : Icons.pending_actions_rounded),
          color: paymentColor,
          size: 16,
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: paymentColor,
          ),
        ),
      ],
    );
  }

  Future<void> _handleTap(BuildContext context, WeekVisualModel week) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (context) {
            final repo = context.read<TrabajoRepositorio>();
            return WeeklyDetailViewmodel(
              ObtenerDetalleSemanal(repo),
              MarcarSemanaComoPagada(repo),
              VerificarSemanaPagada(repo),
              MarcarNegocioSemanaComoPagado(repo),
            );
          },
          child: WeeklyDetailScreen(
            startDate: week.start,
            endDate: week.end,
            weekNumber: week.weekNumber,
          ),
        ),
      ),
    );

    if (result == true) {
      onWeekUpdated();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Coincidencia exacta por fecha de inicio de semana (Lunes)
    // Previene colisiones de número de semana entre años distintos
    final semanasConDatos = weeks.where((week) {
      return viewModel.resumenSemanas.any(
        (r) => _esMismoDia(r.startDate, week.start),
      );
    }).toList();

    final bool estaCargando = viewModel.isLoading;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      padding: const EdgeInsets.only(top: 10, left: 16, right: 16, bottom: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.analytics_outlined, size: 24),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Resumen Semanal:',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: estaCargando
                    ? const Center(child: CircularProgressIndicator())
                    : semanasConDatos.isEmpty
                        ? SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'Aún no hay semanas con actividades registradas este mes.',
                                    style: TextStyle(
                                      fontStyle: FontStyle.italic,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: semanasConDatos.length,
                            padding: EdgeInsets.zero,
                            itemBuilder: (context, index) {
                              final week = semanasConDatos[index];
                              final resumenSemana =
                                  viewModel.resumenSemanas.firstWhere(
                                (r) => _esMismoDia(r.startDate, week.start),
                              );

                              final startDate = week.start;
                              final endDate = week.end;

                              final weekColor = week.color;
                              final paymentColor =
                                  CalendarUiConstants.colorPorEstado(
                                resumenSemana.estaPagada,
                              );

                              final resumenActividades =
                                  resumenSemana.resumenActividades;
                              final total = resumenSemana.total;

                              return Card(
                                elevation: 3,
                                margin:
                                    const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    width: 2,
                                    color: weekColor,
                                  ),
                                ),
                                child: InkWell(
                                  onTap: () => _handleTap(context, week),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 4,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: weekColor,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                        const SizedBox(width: 15),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      'Sem ${week.weekNumber}: '
                                                      '(${startDate.day} ${MonthsConstants.getMonthAbbreviation(startDate.month)} - '
                                                      '${endDate.day} ${MonthsConstants.getMonthAbbreviation(endDate.month)})',
                                                      style: const TextStyle(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  _buildPaymentStatusChip(
                                                    resumenSemana,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 5),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      resumenActividades
                                                              .isNotEmpty
                                                          ? resumenActividades
                                                          : 'Sin resumen de actividades',
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        fontStyle:
                                                            resumenActividades
                                                                    .isEmpty
                                                                ? FontStyle
                                                                    .italic
                                                                : FontStyle
                                                                    .normal,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Text(
                                                    _formatearMoneda(total),
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      fontSize: 16,
                                                      color: paymentColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          color: weekColor,
                                          size: 30,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}
