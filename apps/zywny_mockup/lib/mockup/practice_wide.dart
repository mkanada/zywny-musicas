import 'package:flutter/material.dart';
import 'package:zywny_comum/ui/widgets.dart';
import 'package:zywny_ui/zywny_ui.dart';

import 'practice_state.dart';

/// Barra de topo do layout largo (tablet/desktop) — `Main.dc.html` /
/// `TabletEstudo.dc.html`: "← Biblioteca" à esquerda, título da peça
/// centralizado, indicador de MIDI + engrenagem à direita. É aqui que o
/// título mora nas telas largas — no celular não há espaço para ele.
class WideTopBar extends StatelessWidget {
  const WideTopBar({
    super.key,
    required this.title,
    required this.composer,
    required this.midiConnected,
    required this.onBack,
    required this.onSettings,
  });

  final String title;
  final String composer;
  final bool midiConnected;
  final VoidCallback onBack;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final (name, catalog) = splitTitle(title);
    final subtitle = catalog == null ? composer : '$composer · $catalog';
    return Container(
      height: 56,
      padding: EdgeInsets.symmetric(horizontal: context.zt.space.m),
      decoration: BoxDecoration(
        color: context.zt.colors.panelSide,
        border: Border(
          bottom: BorderSide(color: context.zt.colors.borderPanel),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onBack,
                style: TextButton.styleFrom(
                  foregroundColor: context.zt.colors.ink,
                  padding: EdgeInsets.only(
                    left: context.zt.space.xs,
                    right: context.zt.space.m,
                  ),
                ),
                icon: const Icon(Icons.chevron_left, size: 20),
                label: Text(
                  'Biblioteca',
                  style: context.zt.text.body.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name, style: context.zt.text.title),
              Text(subtitle, style: context.zt.text.captionSmall),
            ],
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Material(
                  color: context.zt.colors.chip,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () {},
                    child: Container(
                      height: 40,
                      padding: EdgeInsets.symmetric(
                        horizontal: context.zt.space.m,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.piano,
                            size: 18,
                            color: context.zt.colors.ink,
                          ),
                          const ZGap.horizontal(ZSpace.s),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: midiConnected
                                  ? context.zt.colors.good
                                  : context.zt.colors.inkMuted,
                            ),
                          ),
                          const ZGap.horizontal(ZSpace.s),
                          Text(
                            'Teclado',
                            style: context.zt.text.caption.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Configurações',
                  onPressed: onSettings,
                  icon: Icon(
                    Icons.settings_outlined,
                    color: context.zt.colors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Faixa de status do treino no layout largo — `Treino.dc.html` /
/// `TabletTreino.dc.html`: selo "Esperando você · mão X" + legenda, mais os
/// contadores por extenso ("23 certas"). Só aparece fora do modo Ouvir —
/// mesmo papel do selo+contadores compactos do celular
/// (`practice_screen.dart`), com espaço para o texto completo.
class WideStatusBar extends StatelessWidget {
  const WideStatusBar({
    super.key,
    required this.mode,
    required this.hand,
    required this.correct,
    required this.reminders,
    required this.mistakes,
  });

  final PracticeMode mode;
  final Hand hand;
  final int correct;
  final int reminders;
  final int mistakes;

  @override
  Widget build(BuildContext context) {
    final otherHand = switch (hand) {
      Hand.direita => 'esquerda',
      Hand.esquerda => 'direita',
      Hand.ambas => null,
    };
    final statusText = mode == PracticeMode.espera
        ? '${mode.statusVerb} você · mão ${hand.label.toLowerCase()}'
        : '${mode.statusVerb} · mão ${hand.label.toLowerCase()}';
    return Container(
      height: 52,
      padding: EdgeInsets.symmetric(horizontal: context.zt.space.xl),
      decoration: BoxDecoration(
        color: context.zt.colors.surface,
        border: Border(bottom: BorderSide(color: context.zt.colors.background)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 32,
                padding: EdgeInsets.symmetric(horizontal: context.zt.space.m),
                decoration: BoxDecoration(
                  color: context.zt.colors.accentSoft,
                  borderRadius: BorderRadius.circular(context.zt.radius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: context.zt.colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const ZGap.horizontal(ZSpace.s),
                    Text(
                      statusText,
                      style: context.zt.text.label.copyWith(
                        color: context.zt.colors.accentDark,
                      ),
                    ),
                  ],
                ),
              ),
              if (otherHand != null) ...[
                const ZGap.horizontal(ZSpace.s),
                Text(
                  'a mão $otherHand toca junto, em cinza',
                  style: context.zt.text.caption,
                ),
              ],
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _counter(context, context.zt.colors.good, correct, 'certas'),
              const ZGap.horizontal(ZSpace.l),
              _counter(context, context.zt.colors.ok, reminders, 'quase'),
              const ZGap.horizontal(ZSpace.l),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '×',
                    style: context.zt.text.body.copyWith(
                      color: context.zt.colors.bad,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const ZGap.horizontal(ZSpace.xs),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$mistakes ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(text: 'errada'),
                      ],
                    ),
                    style: context.zt.text.caption,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _counter(BuildContext context, Color color, int count, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const ZGap.horizontal(ZSpace.xs),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$count ',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: label),
            ],
          ),
          style: context.zt.text.caption,
        ),
      ],
    );
  }
}

/// Setas de página sobre a partitura, no layout largo — `Main.dc.html`
/// mostra "página 1 de 7"; este mockup só tem uma imagem por peça, então
/// os botões ficam desabilitados (decorativos), como ficariam na última
/// página.
class WidePageArrow extends StatelessWidget {
  const WidePageArrow({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: null,
      disabledColor: context.zt.colors.inkMuted,
      icon: Icon(icon, size: 24),
    );
  }
}

/// Barra de transporte inferior do layout largo — `Main.dc.html` /
/// `Treino.dc.html`: tudo que no celular mora atrás do botão "⋯" (modo,
/// mão, andamento, repetir, metrônomo) fica à vista aqui, mais uma barra
/// de progresso do compasso atual e um botão Parar.
class WideTransportBar extends StatelessWidget {
  const WideTransportBar({
    super.key,
    required this.playing,
    required this.onPlayPause,
    required this.onStop,
    required this.measure,
    required this.totalMeasures,
    required this.onMeasureTap,
    required this.tempoPercent,
    required this.onTempoStep,
    required this.hand,
    required this.onHandChanged,
    required this.mode,
    required this.onModeChanged,
    required this.repeatAB,
    required this.onRepeatABChanged,
    required this.metronome,
    required this.onMetronomeChanged,
  });

  final bool playing;
  final VoidCallback onPlayPause;
  final VoidCallback onStop;
  final int measure;
  final int totalMeasures;
  final VoidCallback onMeasureTap;
  final int tempoPercent;
  final ValueChanged<int> onTempoStep;
  final Hand hand;
  final ValueChanged<Hand> onHandChanged;
  final PracticeMode mode;
  final ValueChanged<PracticeMode> onModeChanged;
  final bool repeatAB;
  final ValueChanged<bool> onRepeatABChanged;
  final bool metronome;
  final ValueChanged<bool> onMetronomeChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: context.zt.space.l),
      decoration: BoxDecoration(
        color: context.zt.colors.panelSide,
        border: Border(top: BorderSide(color: context.zt.colors.borderPanel)),
      ),
      child: Row(
        children: [
          IconButton.filled(
            tooltip: playing ? 'Pausar' : 'Tocar',
            onPressed: onPlayPause,
            style: IconButton.styleFrom(
              backgroundColor: context.zt.colors.accent,
              minimumSize: const Size(48, 48),
            ),
            icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          ),
          IconButton(
            tooltip: 'Parar',
            onPressed: onStop,
            color: context.zt.colors.iconQuiet,
            icon: const Icon(Icons.stop_rounded, size: 22),
          ),
          const ZGap.horizontal(ZSpace.m),
          Expanded(child: _progress(context)),
          const ZGap.horizontal(ZSpace.l),
          _tempoStepper(context),
          const ZGap.horizontal(ZSpace.m),
          Segmented<Hand>(
            value: hand,
            options: Hand.values,
            labelOf: (h) => h.shortLabel,
            onChanged: onHandChanged,
            stretch: false,
          ),
          const ZGap.horizontal(ZSpace.m),
          _modeDropdown(context),
          const ZGap.horizontal(ZSpace.m),
          Row(
            children: [
              _toggleIcon(
                context,
                icon: Icons.repeat,
                tooltip: 'Repetir trecho A-B',
                active: repeatAB,
                onTap: () => onRepeatABChanged(!repeatAB),
              ),
              _toggleIcon(
                context,
                icon: Icons.av_timer,
                tooltip: 'Metrônomo',
                active: metronome,
                onTap: () => onMetronomeChanged(!metronome),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _progress(BuildContext context) {
    final fraction = (measure / totalMeasures).clamp(0.0, 1.0);
    return GestureDetector(
      onTap: onMeasureTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Compasso $measure ',
                      style: context.zt.text.captionSmall.copyWith(
                        color: context.zt.colors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(text: 'de $totalMeasures'),
                  ],
                ),
                style: context.zt.text.captionSmall,
              ),
              Text('página 1 de 1', style: context.zt.text.captionSmall),
            ],
          ),
          const ZGap(ZSpace.xs),
          LayoutBuilder(
            builder: (context, constraints) {
              final x = constraints.maxWidth * fraction;
              return SizedBox(
                height: context.zt.space.l,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      top: 5,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: context.zt.colors.borderPanel,
                          borderRadius: BorderRadius.circular(
                            context.zt.radius.pill,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 5,
                      left: 0,
                      width: x,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: context.zt.colors.accent,
                          borderRadius: BorderRadius.circular(
                            context.zt.radius.pill,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: (x - 8).clamp(0.0, constraints.maxWidth - 16),
                      top: 0,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: context.zt.colors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.zt.colors.accent,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _tempoStepper(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Mais devagar',
          onPressed: () => onTempoStep(-5),
          color: context.zt.colors.iconQuiet,
          icon: const Icon(Icons.remove, size: 18),
        ),
        SizedBox(
          width: 56,
          child: Column(
            children: [
              Text('$tempoPercent%', style: context.zt.text.bodyStrong),
              Text('andamento', style: context.zt.text.captionSmall),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Mais depressa',
          onPressed: () => onTempoStep(5),
          color: context.zt.colors.iconQuiet,
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }

  Widget _modeDropdown(BuildContext context) {
    return PopupMenuButton<PracticeMode>(
      tooltip: 'Modo de estudo',
      onSelected: onModeChanged,
      itemBuilder: (context) => [
        for (final m in PracticeMode.values)
          PopupMenuItem(value: m, child: Text(m.label)),
      ],
      child: Container(
        height: 42,
        padding: EdgeInsets.only(
          left: context.zt.space.m,
          right: context.zt.space.s,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: context.zt.colors.border),
          borderRadius: BorderRadius.circular(context.zt.radius.s),
          color: context.zt.colors.surface,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              mode.label,
              style: context.zt.text.caption.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const ZGap.horizontal(ZSpace.xs),
            Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: context.zt.colors.ink,
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleIcon(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required bool active,
    required VoidCallback onTap,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      isSelected: active,
      color: context.zt.colors.iconQuiet,
      selectedIcon: Icon(icon, color: context.zt.colors.accent),
      style: IconButton.styleFrom(
        backgroundColor: active
            ? context.zt.colors.accentSoft
            : Colors.transparent,
      ),
      icon: Icon(icon),
    );
  }
}
