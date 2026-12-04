import 'package:flutter/material.dart';
import 'package:zywny_bloc/zywny_bloc.dart';
import 'package:zywny_clock/zywny_clock.dart';
import 'package:zywny_ui/zywny_ui.dart';

import 'library_cubit.dart';
import 'models.dart';
import 'practice_state.dart';
import 'practice_screen.dart';

/// Tela inicial, em retrato — `CelularBiblioteca.dc.html`.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, required this.clock});

  /// O relógio do app (CT05f), que a tela de estudo recebe ao abrir.
  final AppClock clock;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LibraryCubit()..iniciar(),
      child: _LibraryView(clock: clock),
    );
  }
}

/// A tela: a busca, a ordem e a lista vêm do [LibraryCubit] acima dela.
class _LibraryView extends StatelessWidget {
  const _LibraryView({required this.clock});

  final AppClock clock;

  // A peça "em andamento" mostrada no card "continuar" — mockup fixo, como
  // no artboard (Little bird, compasso 4 de 41, Espera, mão direita, 80%).
  static const _continuing = PracticeArgs(
    title: 'Little bird, op. 43 nº 4',
    composer: 'Edvard Grieg',
    mode: PracticeMode.espera,
    hand: Hand.direita,
    tempoPercent: 80,
    measure: 4,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.zt.colors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.zt.space.l,
            context.zt.space.m,
            context.zt.space.l,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context),
              const ZGap(ZSpace.m),
              _searchField(context),
              const ZGap(ZSpace.m),
              _continueCard(context),
              const ZGap(ZSpace.m),
              _sortChips(context),
              const ZGap(ZSpace.xs),
              Expanded(child: _list(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Biblioteca', style: context.zt.text.display),
        Row(
          children: [
            _botaoMidi(context),
            const ZGap.horizontal(ZSpace.xs),
            _IconPillButton(
              tooltip: 'Abrir arquivo',
              onTap: () {},
              background: context.zt.colors.accent,
              circle: true,
              child: Icon(
                Icons.add,
                color: context.zt.colors.onAccent,
                size: 20,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// O indicador do teclado MIDI: o ponto verde quando ligado.
  Widget _botaoMidi(BuildContext context) {
    return BlocSelector<LibraryCubit, LibraryState, bool>(
      selector: (state) => state.midiConnected,
      builder: (context, conectado) => _IconPillButton(
        tooltip: conectado
            ? 'Teclado MIDI conectado'
            : 'Teclado MIDI desconectado',
        onTap: context.read<LibraryCubit>().alternarMidi,
        background: context.zt.colors.chip,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.piano, size: 18, color: context.zt.colors.ink),
            const ZGap.horizontal(ZSpace.xs),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: conectado
                    ? context.zt.colors.good
                    : context.zt.colors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchField(BuildContext context) {
    return SizedBox(
      height: 44,
      child: TextField(
        onChanged: context.read<LibraryCubit>().buscar,
        style: context.zt.text.body,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Buscar título ou compositor',
          hintStyle: TextStyle(color: context.zt.colors.inkCaption),
          prefixIcon: Icon(
            Icons.search,
            color: context.zt.colors.inkCaption,
            size: 20,
          ),
          filled: true,
          fillColor: context.zt.colors.surface,
          contentPadding: EdgeInsets.symmetric(vertical: context.zt.space.m),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(context.zt.radius.m),
            borderSide: BorderSide(color: context.zt.colors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(context.zt.radius.m),
            borderSide: BorderSide(color: context.zt.colors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(context.zt.radius.m),
            borderSide: BorderSide(color: context.zt.colors.accent),
          ),
        ),
      ),
    );
  }

  Widget _continueCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        context.zt.space.l,
        context.zt.space.m,
        context.zt.space.m,
        context.zt.space.m,
      ),
      decoration: BoxDecoration(
        color: context.zt.colors.surface,
        borderRadius: BorderRadius.circular(context.zt.radius.m),
        border: Border.all(color: context.zt.colors.borderSoft),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'CONTINUAR',
                  style: context.zt.text.label.copyWith(
                    color: context.zt.colors.accent,
                    letterSpacing: 0.06,
                  ),
                ),
                const ZGap(ZSpace.xxs),
                Text(_continuing.title, style: context.zt.text.bodyStrong),
                Text(
                  'Compasso ${_continuing.measure} de '
                  '${_continuing.totalMeasures} · ${_continuing.mode.label} · '
                  'mão ${_continuing.hand.label.toLowerCase()} · '
                  '${_continuing.tempoPercent}%',
                  style: context.zt.text.caption,
                ),
              ],
            ),
          ),
          _IconPillButton(
            tooltip: 'Continuar estudo',
            onTap: () => _openPiece(context, _continuing),
            background: context.zt.colors.accent,
            circle: true,
            size: 48,
            child: Icon(
              Icons.play_arrow,
              color: context.zt.colors.onAccent,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sortChips(BuildContext context) {
    const order = [
      SortKey.recent,
      SortKey.score,
      SortKey.title,
      SortKey.composer,
    ];
    return SizedBox(
      height: 36,
      child: BlocBuilder<LibraryCubit, LibraryState>(
        builder: (context, state) => ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: order.length,
          separatorBuilder: (_, _) => const ZGap.horizontal(ZSpace.s),
          itemBuilder: (context, i) {
            final key = order[i];
            return _SortChip(
              label: '${labelFor(key)}${state.sort.arrowFor(key)}',
              selected: state.sort.key == key,
              onTap: () => context.read<LibraryCubit>().ordenar(key),
            );
          },
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    return BlocBuilder<LibraryCubit, LibraryState>(
      builder: (context, state) {
        final pieces = state.filtradas;
        if (pieces.isEmpty) {
          return Center(
            child: Text(
              'Nenhuma partitura encontrada',
              style: context.zt.text.caption,
            ),
          );
        }
        return ListView.separated(
          itemCount: pieces.length,
          separatorBuilder: (_, _) =>
              Divider(height: 1, color: context.zt.colors.borderSoft),
          itemBuilder: (context, i) {
            final p = pieces[i];
            return InkWell(
              onTap: () => _openPiece(
                context,
                PracticeArgs(title: p.title, composer: p.composer),
              ),
              child: SizedBox(
                height: 64,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            p.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.zt.text.bodyStrong,
                          ),
                          Text(
                            '${p.composer} · ${whenStudied(p.daysAgo)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.zt.text.caption,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scoreBandColor(p.score),
                      ),
                    ),
                    const ZGap.horizontal(ZSpace.xs),
                    SizedBox(
                      width: 30,
                      child: Text(
                        p.score?.toString() ?? '—',
                        textAlign: TextAlign.right,
                        style: context.zt.text.bodyStrong.copyWith(
                          color: p.score == null
                              ? context.zt.colors.inkMuted
                              : context.zt.colors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openPiece(BuildContext context, PracticeArgs args) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeScreen(clock: clock, args: args),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.zt.colors.ink : context.zt.colors.surface,
      borderRadius: BorderRadius.circular(context.zt.radius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(context.zt.radius.pill),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: EdgeInsets.symmetric(horizontal: context.zt.space.m),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(context.zt.radius.pill),
            border: Border.all(
              color: selected
                  ? context.zt.colors.ink
                  : context.zt.colors.border,
            ),
          ),
          child: Text(
            label,
            style: context.zt.text.label.copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? context.zt.colors.onAccent
                  : context.zt.colors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _IconPillButton extends StatelessWidget {
  const _IconPillButton({
    required this.tooltip,
    required this.onTap,
    required this.background,
    required this.child,
    this.circle = false,
    this.size = 44,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Color background;
  final Widget child;
  final bool circle;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (circle) {
      return Tooltip(
        message: tooltip,
        child: Material(
          color: background,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(child: child),
            ),
          ),
        ),
      );
    }
    // Pílula que abraça o conteúdo (ex.: o indicador de MIDI), não um
    // círculo fixo — `height:44px;padding:0 10px;border-radius:22px` no
    // artboard.
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: size,
            padding: EdgeInsets.symmetric(horizontal: context.zt.space.s),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}
