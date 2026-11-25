import 'package:flutter/material.dart';
import 'package:mi_semana/core/ui/toast/app_toast.dart';
import 'package:mi_semana/core/ui/widgets/blocking_loading_overlay.dart';
import 'package:mi_semana/features/work/domain/entities/constants/months_constants.dart';
import 'package:mi_semana/features/work/domain/entities/constants/work_constants.dart';
import 'package:mi_semana/features/work/domain/entities/detalle_semana.dart';
import 'package:mi_semana/features/work/presentation/constants/calendar_ui_constants.dart';
import 'package:mi_semana/features/work/presentation/screens/dialogs/weekly_payment_confirmation_dialog.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/weekly_detail_viewmodel.dart';
import 'package:provider/provider.dart';

// =========================================================================
// WEEKLY DETAIL SCREEN
// =========================================================================

class WeeklyDetailScreen extends StatefulWidget {
  final DateTime startDate;
  final DateTime endDate;
  final int weekNumber;

  const WeeklyDetailScreen({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.weekNumber,
  });

  @override
  State<WeeklyDetailScreen> createState() => _WeeklyDetailScreenState();
}

class _WeeklyDetailScreenState extends State<WeeklyDetailScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WeeklyDetailViewmodel>().cargarSemana(
        widget.startDate,
        widget.endDate,
        widget.weekNumber,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final dailyVM = context.watch<WeeklyDetailViewmodel>();
    final uiMessage = dailyVM.uiMessage;

    if (uiMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        AppToast.show(
          context,
          message: uiMessage.text,
          isSuccess: uiMessage.success,
        );

        dailyVM.clearUiMessage();
      });
    }
  }

  // =========================================================================
  // HELPERS (UI PURO)
  // =========================================================================

  Color _obtenerColorTrabajo(int colorId) {
    final map = WorkConstants.coloresMap[colorId];
    return map != null ? map['color'] as Color : Colors.grey;
  }

  IconData _obtenerIconoTrabajo(int iconoId) {
    final map = WorkConstants.iconosMap[iconoId];
    return map != null ? map['icono'] as IconData : Icons.help_outline;
  }

  String _formatearMoneda(double monto) {
    return 'S/ ${monto.toStringAsFixed(2)}';
  }

  String _formatearRangoSemanas(DateTime start, DateTime end) {
    final startDay = start.day;
    final endDay = end.day;

    final startMonth = MonthsConstants.getMonthAbbreviation(start.month);
    final endMonth = MonthsConstants.getMonthAbbreviation(end.month);

    if (start.month == end.month) {
      return '$startDay al $endDay de $startMonth';
    }

    return '$startDay $startMonth al $endDay $endMonth';
  }

  String _formatearMesesRango(DateTime start, DateTime end) {
    if (start.month == end.month) {
      return '${MonthsConstants.getMonthFullName(start.month)} ${start.year}';
    }

    final startMonth = MonthsConstants.getMonthAbbreviation(start.month);
    final endMonth = MonthsConstants.getMonthFullName(end.month);

    return '$startMonth - $endMonth ${end.year}';
  }

  // =========================================================================
  // BUILD
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<WeeklyDetailViewmodel>();

    if (vm.isLoading || vm.semana == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final semana = vm.semana!;

    final isBlocking = vm.isSaving;
    return BlockingLoadingOverlay(
      isBlocking: isBlocking,
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.light
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: Text('Resumen de semana ${semana.weekNumber}')),
        extendBodyBehindAppBar: true,
        body: Column(
          children: [
            _buildHeader(context, semana),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withAlpha(245),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    vertical: 25,
                    horizontal: 25,
                  ),
                  children: [
                    // ── SECCIÓN NEGOCIOS (solo si hay múltiples) ──────────
                    if (semana.tieneMultiplesNegocios) ...[
                      const Text(
                        'POR NEGOCIO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...semana.negocios.map(
                        (neg) => _NegocioCard(
                          negocio: neg,
                          formatearMoneda: _formatearMoneda,
                          onCambiarPago: () async {
                            final negVm =
                                context.read<WeeklyDetailViewmodel>();
                            await negVm.cambiarEstadoPagoNegocio(
                              negocioId: neg.negocioId,
                              nuevoEstado: !neg.estaPagado,
                            );
                          },
                        ),
                      ),
                      const Divider(height: 32),
                      const Text(
                        'DETALLE POR DÍA',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    // ── DÍAS ─────────────────────────────────────────────
                    ...semana.dias.map(
                      (dia) => _DiaDetailCard(
                        dia: dia,
                        formatearMoneda: _formatearMoneda,
                        obtenerColorTrabajo: _obtenerColorTrabajo,
                        obtenerIconoTrabajo: _obtenerIconoTrabajo,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildFooter(context, semana),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // HEADER & FOOTER
  // =========================================================================

  Widget _buildHeader(
    BuildContext context,
    DetalleSemana semana,
  ) {
    final topPadding = MediaQuery.of(context).padding.top + kToolbarHeight;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPadding, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Periodo: ${_formatearRangoSemanas(widget.startDate, widget.endDate)}',
            style: TextStyle(color: Colors.white.withAlpha(180)),
          ),
          const SizedBox(height: 4),
          Text(
            _formatearMesesRango(widget.startDate, widget.endDate),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Ganado:',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                _formatearMoneda(semana.total),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          if (semana.totalCobrado > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ya cobrado en mano:',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
                Text(
                  _formatearMoneda(semana.totalCobrado),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'SALDO POR COBRAR:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Text(
                _formatearMoneda(semana.totalPendiente),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: semana.totalPendiente == 0
                      ? Colors.greenAccent
                      : Colors.amberAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(
    BuildContext context,
    DetalleSemana semana,
  ) {
    final bool isPaid = semana.estaPagada;
    final Color statusColor = CalendarUiConstants.colorPorEstado(isPaid);
    final bool multiNegocios = semana.tieneMultiplesNegocios;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(60),
            blurRadius: 2,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).padding.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                multiNegocios ? 'ESTADO GENERAL:' : 'ESTADO DE SEMANA:',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.4,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(50),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPaid ? Icons.check_circle : Icons.pending,
                      size: 16,
                      color: statusColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isPaid ? 'PAGADA COMPLETA' : 'TIENE SALDO PENDIENTE',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            // Con múltiples negocios usamos OutlinedButton para que las
            // cards de negocio sean el CTA principal y este sea secundario.
            child: multiNegocios
                ? OutlinedButton.icon(
                    onPressed: () async {
                      final vm = context.read<WeeklyDetailViewmodel>();
                      final navigator = Navigator.of(context);
                      final bool nuevoEstado = !isPaid;

                      final confirmacion = await showDialog<bool>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => WeeklyPaymentConfirmationDialog(
                          weekNumber: semana.weekNumber,
                          total: semana.totalPendiente > 0
                              ? semana.totalPendiente
                              : semana.total,
                          nuevoEstado: nuevoEstado,
                          formatearMoneda: _formatearMoneda,
                        ),
                      );

                      if (!mounted || confirmacion != true) return;

                      final ok = await vm.cambiarEstadoPagoSemana(nuevoEstado);
                      if (!mounted || !ok) return;

                      navigator.pop(true);
                    },
                    icon: Icon(
                      isPaid
                          ? Icons.remove_circle_outline
                          : Icons.check_circle_outline,
                    ),
                    label: Text(
                      isPaid
                          ? 'DESMARCAR SEMANA COMPLETA'
                          : 'MARCAR TODA LA SEMANA COMO PAGADA',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  )
                : ElevatedButton.icon(
                    onPressed: () async {
                      final vm = context.read<WeeklyDetailViewmodel>();
                      final navigator = Navigator.of(context);
                      final bool nuevoEstado = !isPaid;

                      final confirmacion = await showDialog<bool>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => WeeklyPaymentConfirmationDialog(
                          weekNumber: semana.weekNumber,
                          total: semana.totalPendiente > 0
                              ? semana.totalPendiente
                              : semana.total,
                          nuevoEstado: nuevoEstado,
                          formatearMoneda: _formatearMoneda,
                        ),
                      );

                      if (!mounted || confirmacion != true) return;

                      final ok = await vm.cambiarEstadoPagoSemana(nuevoEstado);
                      if (!mounted || !ok) return;

                      navigator.pop(true);
                    },
                    icon: const Icon(
                      Icons.check_circle_outline,
                      color: Colors.white,
                    ),
                    label: Text(
                      isPaid
                          ? 'MARCAR COMO PENDIENTE'
                          : (semana.totalCobrado > 0
                              ? 'LIQUIDAR SALDO PENDIENTE'
                              : 'MARCAR COMO PAGADA'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// =========================================================================
// NEGOCIO CARD
// =========================================================================

class _NegocioCard extends StatelessWidget {
  final ResumenNegocioSemanal negocio;
  final String Function(double) formatearMoneda;
  final VoidCallback onCambiarPago;

  const _NegocioCard({
    required this.negocio,
    required this.formatearMoneda,
    required this.onCambiarPago,
  });

  @override
  Widget build(BuildContext context) {
    final colorNegocio = WorkConstants.coloresMap[negocio.colorId]?['color'] as Color? ?? Colors.blueGrey;
    final icono = WorkConstants.iconosMap[negocio.iconoId]?['icono'] as IconData? ?? Icons.business;
    final estaPagado = negocio.estaPagado;
    final pendiente = negocio.totalPendiente;
    final statusColor = estaPagado ? Colors.green : Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: estaPagado
              ? Colors.green.withAlpha(80)
              : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // — Encabezado con icono + nombre + badge estado —
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colorNegocio,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icono, size: 18, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    negocio.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(40),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        estaPagado
                            ? Icons.check_circle
                            : Icons.schedule,
                        size: 12,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        estaPagado ? 'Cobrado' : 'Pendiente',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // — Totales —
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMontoItem(
                  'Total',
                  formatearMoneda(negocio.total),
                  Colors.grey,
                ),
                if (negocio.totalCobrado > 0)
                  _buildMontoItem(
                    'Cobrado',
                    formatearMoneda(negocio.totalCobrado),
                    Colors.green,
                  ),
                _buildMontoItem(
                  'Por cobrar',
                  formatearMoneda(pendiente),
                  pendiente == 0 ? Colors.green : Colors.orange,
                  large: true,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // — Botón acción —
            SizedBox(
              width: double.infinity,
              child: estaPagado
                  ? OutlinedButton.icon(
                      onPressed: onCambiarPago,
                      icon: const Icon(Icons.undo, size: 16),
                      label: const Text('Marcar como pendiente'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: onCambiarPago,
                      icon: const Icon(
                        Icons.payments_outlined,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: Text(
                        pendiente > 0
                            ? 'COBRAR ${formatearMoneda(pendiente)}'
                            : 'MARCAR COMO COBRADO',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorNegocio,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMontoItem(
    String label,
    String valor,
    Color color, {
    bool large = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade500,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          valor,
          style: TextStyle(
            fontSize: large ? 18 : 14,
            fontWeight: large ? FontWeight.w800 : FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

// =========================================================================
// DIA DETAIL CARD
// =========================================================================

class _DiaDetailCard extends StatelessWidget {
  final DetalleDia dia;
  final String Function(double) formatearMoneda;
  final Color Function(int) obtenerColorTrabajo;
  final IconData Function(int) obtenerIconoTrabajo;

  const _DiaDetailCard({
    required this.dia,
    required this.formatearMoneda,
    required this.obtenerColorTrabajo,
    required this.obtenerIconoTrabajo,
  });

  @override
  Widget build(BuildContext context) {
    final tieneComentarioDia =
        dia.comentario != null && dia.comentario!.trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          if (tieneComentarioDia)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.amber.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.withAlpha(90)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sticky_note_2_outlined,
                    size: 14,
                    color: Colors.amber[700],
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      dia.comentario!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ...dia.actividades.map(_buildActividadRow),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              MonthsConstants.formatFullDateWithDay(dia.fecha),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatearMoneda(dia.total),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildActividadRow(DetalleActividad act) {
    final color = obtenerColorTrabajo(act.colorId);
    final icono = obtenerIconoTrabajo(act.iconoId);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Icon(icono, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${act.nombre} (x${act.cantidad})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            act.estaPagado
                                ? Icons.check_circle_outline
                                : Icons.schedule,
                            size: 12,
                            color: act.estaPagado ? Colors.green : Colors.orange,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            act.estaPagado ? 'Cobrado en mano' : 'Por cobrar',
                            style: TextStyle(
                              fontSize: 11,
                              color:
                                  act.estaPagado ? Colors.green : Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (act.comentario != null &&
                          act.comentario!.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.notes,
                              size: 12,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                act.comentario!,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatearMoneda(act.subtotal),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
