import 'package:flutter/material.dart';
import 'package:mi_semana/core/state/flag_listenable.dart';
import 'package:mi_semana/core/ui/toast/app_toast.dart';
import 'package:mi_semana/core/ui/widgets/confirm_delete_dialog.dart';
import 'package:mi_semana/features/work/domain/entities/trabajo_catalogo.dart';
import 'package:mi_semana/features/work/domain/entities/constants/work_constants.dart';
import 'package:mi_semana/features/work/presentation/screens/catalog_business_screen.dart';
import 'package:mi_semana/features/work/presentation/viewmodels/catalog_work_viewmodel.dart';
import 'package:provider/provider.dart';
import 'catalog_form_work_screen.dart';

class CatalogWorkScreen extends StatefulWidget {
  const CatalogWorkScreen({super.key});

  @override
  State<CatalogWorkScreen> createState() => _CatalogWorkScreenState();
}

class _CatalogWorkScreenState extends State<CatalogWorkScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CatalogWorkViewmodel>().cargarTrabajos();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final viewModel = context.watch<CatalogWorkViewmodel>();
    final uiMessage = viewModel.uiMessage;

    if (uiMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        AppToast.show(
          context,
          message: uiMessage.text,
          isSuccess: uiMessage.success,
        );

        viewModel.clearUiMessage();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CatalogWorkViewmodel>();
    //loading
    if (viewModel.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    //body
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Trabajos'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.business_outlined),
            tooltip: 'Mis Negocios',
            onPressed: () => _navigateToBusinesses(context),
          ),
        ],
      ),
      body: _buildContent(viewModel),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
    );
  }

  Widget _buildContent(CatalogWorkViewmodel viewModel) {
    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          12,
          12,
          12,
          80 + MediaQuery.of(context).viewPadding.bottom,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withAlpha(20),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Theme.of(context).primaryColor.withAlpha(70),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: Theme.of(context).primaryColor,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Registra aquí tus labores o actividades (ej. Cargar, Turno mañana, Reparto) con su pago base. Opcionalmente puedes asignarles un negocio desde el ícono de arriba.',
                    style: TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (viewModel.trabajos.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('No hay trabajos registrados.')),
            )
          else
            ...viewModel.trabajos.map((trabajo) {
              final color =
                  WorkConstants.coloresMap[trabajo.color]?['color'] as Color? ??
                  Colors.grey;

              final icon =
                  WorkConstants.iconosMap[trabajo.icono]?['icono'] as IconData? ??
                  Icons.work;

              return _WorkItemCard(
                trabajo: trabajo,
                color: color,
                icon: icon,
                onEdit: () => _navigateToForm(context, trabajo: trabajo),
                onDelete: () =>
                    _confirmarEliminar(trabajo.id!, trabajo.nombre),
              );
            }),
        ],
      ),
    );
  }

  void _confirmarEliminar(int id, String nombre) {
    final viewModel = context.read<CatalogWorkViewmodel>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return FlagListenableBuilder(
          notifier: viewModel,
          selector: (vm) => vm.isDeleting,
          builder: (isDeleting) {
            return ConfirmDeleteDialog(
              itemName: nombre,
              isLoading: isDeleting,
              onConfirm: () async {
                await viewModel.eliminarTrabajo(id);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
              },
            );
          },
        );
      },
    );
  }

  void _navigateToForm(BuildContext context, {Trabajo? trabajo}) {
    final viewModel = context.read<CatalogWorkViewmodel>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: viewModel,
          child: CatalogFormWorkScreen(trabajo: trabajo),
        ),
      ),
    );
  }

  void _navigateToBusinesses(BuildContext context) {
    final viewModel = context.read<CatalogWorkViewmodel>();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: viewModel,
          child: const CatalogBusinessScreen(),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// WORK ITEM CARD
/// ---------------------------------------------------------------------------

class _WorkItemCard extends StatelessWidget {
  final Trabajo trabajo;
  final Color color;
  final IconData icon;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _WorkItemCard({
    required this.trabajo,
    required this.color,
    required this.icon,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// -------------------------------
          /// Información principal
          /// -------------------------------
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withAlpha(50),
                child: Icon(icon, color: color),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trabajo.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      "Pago predeterminado: "
                      "S/. ${trabajo.pagoPredeterminado.toStringAsFixed(2)}",
                      style: const TextStyle(fontSize: 14),
                    ),

                    if (trabajo.negocioNombre != null &&
                        trabajo.negocioNombre!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withAlpha(25),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Theme.of(context).primaryColor.withAlpha(80),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.business,
                              size: 13,
                              color: Theme.of(context).primaryColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              trabajo.negocioNombre!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          /// -------------------------------
          /// Acciones
          /// -------------------------------
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, size: 18),
                label: const Text("Editar"),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              ElevatedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete, size: 18),
                label: const Text("Eliminar"),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
