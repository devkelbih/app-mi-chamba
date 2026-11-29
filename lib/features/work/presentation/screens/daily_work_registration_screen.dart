import 'package:flutter/material.dart';
import 'package:mi_semana/core/state/flag_listenable.dart';
import 'package:mi_semana/core/ui/toast/app_toast.dart';
import 'package:mi_semana/core/ui/widgets/blocking_loading_overlay.dart';
import 'package:mi_semana/core/ui/widgets/confirm_delete_dialog.dart';
import 'package:mi_semana/features/work/domain/entities/constants/months_constants.dart';
import 'package:mi_semana/features/work/domain/entities/constants/work_constants.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_catalogo.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_dia_detalle.dart';
import 'package:mi_semana/features/work/presentation/screens/catalog_form_work_screen.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/catalog_work_viewmodel.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/daily_work_registration_viewmodel.dart';
import 'package:mi_semana/features/work/presentation/widgets/select_work_modal_widget.dart';
import 'package:provider/provider.dart';

class DailyWorkRegistrationScreen extends StatefulWidget {
  final DateTime selectedDay;

  const DailyWorkRegistrationScreen({super.key, required this.selectedDay});

  @override
  State<DailyWorkRegistrationScreen> createState() =>
      _DailyWorkRegistrationScreenState();
}

class _DailyWorkRegistrationScreenState
    extends State<DailyWorkRegistrationScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final catalogVM = context.read<CatalogWorkViewmodel>();
      if (catalogVM.trabajos.isEmpty) {
        catalogVM.cargarTrabajos();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final dailyVM = context.watch<DailyWorkRegistrationViewmodel>();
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

  void _mostrarModalAgregarTrabajo() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SelectWorkModalWidget(
        onWorkSelected: _agregarTrabajoAlDia,
        onAddNewWork: _navegarAAgregarTrabajo,
      ),
    );
  }

  Future<void> _navegarAAgregarTrabajo() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CatalogFormWorkScreen(),
      ),
    );

    if (result == true && mounted) {
      final catalogVM = context.read<CatalogWorkViewmodel>();
      await catalogVM.cargarTrabajos();
      _mostrarModalAgregarTrabajo();
    }
  }

  void _agregarTrabajoAlDia(Trabajo trabajo) {
    final dailyVM = context.read<DailyWorkRegistrationViewmodel>();

    final existing = dailyVM.detalles
        .where((d) => d.trabajoId == trabajo.id)
        .firstOrNull;

    if (existing != null) {
      dailyVM.actualizarDetalle(
        trabajo.id!,
        existing.copyWith(cantidad: existing.cantidad + 1),
      );
    } else {
      dailyVM.agregarDetalle(
        TrabajoDiaDetalle(
          trabajoId: trabajo.id!,
          cantidad: 1,
          pago: trabajo.pagoPredeterminado,
          estaPagado: false,
        ),
        widget.selectedDay,
      );
    }
  }

  Future<void> _mostrarDialogoComentario({
    required String titulo,
    String? comentarioInicial,
    required void Function(String?) onGuardar,
  }) async {
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => _ComentarioDialog(
        titulo: titulo,
        comentarioInicial: comentarioInicial,
      ),
    );

    if (result != null && mounted) {
      onGuardar(result);
    }
  }

  Future<void> _guardarDia() async {
    final dailyVM = context.read<DailyWorkRegistrationViewmodel>();
    final saved = await dailyVM.guardarTrabajoDia();

    if (!mounted) return;
    if (saved) Navigator.pop(context, true);
  }

  void _confirmarEliminarDia() {
    final viewModel = context.read<DailyWorkRegistrationViewmodel>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return FlagListenableBuilder(
          notifier: viewModel,
          selector: (vm) => vm.isDeleting,
          builder: (isDeleting) {
            return ConfirmDeleteDialog(
              itemName: "todo el registro del día",
              isLoading: isDeleting,
              onConfirm: () async {
                final eliminado = await viewModel.eliminarTodosLosTrabajos();

                if (!dialogContext.mounted) return;

                Navigator.pop(dialogContext);

                if (eliminado && mounted) {
                  Navigator.pop(context, true);
                }
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dailyVM = context.watch<DailyWorkRegistrationViewmodel>();
    final detalles = dailyVM.detalles;

    final existeRegistroDia = dailyVM.trabajoDiaActual?.id != null;
    final hayCambiosPuedeGuardar = dailyVM.puedeGuardar;

    if (dailyVM.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isBlocking = dailyVM.isSaving || dailyVM.isDeleting;
    return BlockingLoadingOverlay(
      isBlocking: isBlocking,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Registro - ${MonthsConstants.formatFullDateWithDay(widget.selectedDay)}',
          ),
          centerTitle: true,
          actions: [
            if (existeRegistroDia)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _confirmarEliminarDia,
              ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Trabajos que realizaste hoy',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _mostrarDialogoComentario(
                      titulo: 'Nota general del día',
                      comentarioInicial: dailyVM.comentarioDia,
                      onGuardar: (texto) => dailyVM.actualizarComentarioDia(
                        texto,
                        widget.selectedDay,
                      ),
                    ),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: dailyVM.comentarioDia != null
                            ? Theme.of(context).primaryColor.withAlpha(25)
                            : Colors.grey.withAlpha(40),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: dailyVM.comentarioDia != null
                              ? Theme.of(context).primaryColor.withAlpha(90)
                              : Colors.grey.withAlpha(70),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            dailyVM.comentarioDia != null
                                ? Icons.sticky_note_2_outlined
                                : Icons.note_add_outlined,
                            size: 18,
                            color: dailyVM.comentarioDia != null
                                ? Theme.of(context).primaryColor
                                : Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              dailyVM.comentarioDia ??
                                  'Agregar comentario general del día (opcional)',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontStyle: dailyVM.comentarioDia != null
                                    ? FontStyle.normal
                                    : FontStyle.italic,
                                color: dailyVM.comentarioDia != null
                                    ? null
                                    : Colors.grey,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.edit_outlined,
                            size: 15,
                            color: Colors.grey[500],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: detalles.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.work_outline, size: 48, color: Colors.red),
                          SizedBox(height: 16),
                          Text('Aún no registraste ninguna actividad.'),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: detalles.length,
                      itemBuilder: (_, i) => _buildTrabajoItem(detalles[i]),
                    ),
            ),
            _buildResumen(detalles, hayCambiosPuedeGuardar),
          ],
        ),
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 140),
          child: FloatingActionButton.extended(
            onPressed: _mostrarModalAgregarTrabajo,
            icon: const Icon(Icons.add),
            label: const Text("Agregar"),
          ),
        ),
      ),
    );
  }

  Widget _buildTrabajoItem(TrabajoDiaDetalle detalle) {
    final catalogVM = context.read<CatalogWorkViewmodel>();

    final trabajo = catalogVM.trabajos.firstWhere(
      (t) => t.id == detalle.trabajoId,
      orElse: () => Trabajo(
        id: detalle.trabajoId,
        nombre: 'Trabajo',
        pagoPredeterminado: detalle.pago,
        color: 1,
        icono: 1,
      ),
    );

    final subtotal = detalle.cantidad * detalle.pago;

    final color =
        WorkConstants.coloresMap[trabajo.color]?['color'] as Color? ??
        Colors.grey;
    final icon =
        WorkConstants.iconosMap[trabajo.icono]?['icono'] as IconData? ??
        Icons.work;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.withAlpha(50),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withAlpha(100),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trabajo.nombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'x${detalle.cantidad} - S/. ${detalle.pago.toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Botón interactivo para alternar estado de pago (Cobrado vs Por cobrar)
                    InkWell(
                      onTap: () {
                        context
                            .read<DailyWorkRegistrationViewmodel>()
                            .alternarEstadoPago(detalle.trabajoId);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: detalle.estaPagado
                              ? Colors.green.withAlpha(40)
                              : Colors.orange.withAlpha(40),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                detalle.estaPagado ? Colors.green : Colors.orange,
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              detalle.estaPagado
                                  ? Icons.check_circle_outline
                                  : Icons.schedule,
                              size: 13,
                              color: detalle.estaPagado
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              detalle.estaPagado
                                  ? 'Cobrado en mano'
                                  : 'Por cobrar',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: detalle.estaPagado
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Botón para agregar/editar nota independiente del trabajo
                    InkWell(
                      onTap: () => _mostrarDialogoComentario(
                        titulo: 'Nota: ${trabajo.nombre}',
                        comentarioInicial: detalle.comentario,
                        onGuardar: (texto) {
                          context
                              .read<DailyWorkRegistrationViewmodel>()
                              .actualizarComentarioDetalle(
                                detalle.trabajoId,
                                texto,
                              );
                        },
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: detalle.comentario != null
                              ? Colors.blue.withAlpha(30)
                              : Colors.grey.withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: detalle.comentario != null
                                ? Colors.blue.withAlpha(120)
                                : Colors.grey.withAlpha(90),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.comment_outlined,
                              size: 12,
                              color: detalle.comentario != null
                                  ? Colors.blue
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              detalle.comentario != null
                                  ? 'Editar nota'
                                  : 'Nota',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: detalle.comentario != null
                                    ? Colors.blue
                                    : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (detalle.comentario != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.notes,
                        size: 13,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          detalle.comentario!,
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey[400],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Text(
            'S/. ${subtotal.toStringAsFixed(2)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.green,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () {
              context.read<DailyWorkRegistrationViewmodel>().eliminarDetalle(
                detalle.trabajoId,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildResumen(List<TrabajoDiaDetalle> detalles, bool enabled) {
    final total = detalles.fold(0.0, (t, d) => t + (d.cantidad * d.pago));
    final cobrado = detalles
        .where((d) => d.estaPagado)
        .fold(0.0, (t, d) => t + (d.cantidad * d.pago));
    final pendiente = total - cobrado;

    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total de la jornada:',
                  style: TextStyle(fontSize: 16),
                ),
                Text(
                  'S/. ${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (cobrado > 0 && pendiente > 0) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Cobrado en mano:',
                    style: TextStyle(fontSize: 13, color: Colors.green),
                  ),
                  Text(
                    'S/. ${cobrado.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Saldo por cobrar:',
                    style: TextStyle(fontSize: 13, color: Colors.orange),
                  ),
                  Text(
                    'S/. ${pendiente.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: enabled ? _guardarDia : null,
                child: const Text(
                  'GUARDAR DÍA',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComentarioDialog extends StatefulWidget {
  final String titulo;
  final String? comentarioInicial;

  const _ComentarioDialog({
    required this.titulo,
    this.comentarioInicial,
  });

  @override
  State<_ComentarioDialog> createState() => _ComentarioDialogState();
}

class _ComentarioDialogState extends State<_ComentarioDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.comentarioInicial ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tieneInicial =
        widget.comentarioInicial != null && widget.comentarioInicial!.isNotEmpty;

    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _controller,
        maxLines: 4,
        minLines: 2,
        maxLength: 250,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: 'Ej. Me pagaron pasajes, salí temprano...',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        if (tieneInicial)
          TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: const Text(
              'Quitar nota',
              style: TextStyle(color: Colors.red),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
