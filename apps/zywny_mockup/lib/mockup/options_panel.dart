import 'package:flutter/material.dart';
import 'package:zywny_comum/ui/widgets.dart';
import 'package:zywny_ui/zywny_ui.dart';

import 'practice_state.dart';

/// Gaveta lateral de opções — `CelularPainel.dc.html`: modo, mão, tamanho da
/// partitura, andamento e os dois interruptores (repetir A-B, metrônomo).
class OptionsPanel extends StatelessWidget {
  const OptionsPanel({
    super.key,
    required this.mode,
    required this.onModeChanged,
    required this.hand,
    required this.onHandChanged,
    required this.size,
    required this.onSizeChanged,
    required this.tempoPercent,
    required this.onTempoChanged,
    required this.repeatAB,
    required this.onRepeatABChanged,
    required this.metronome,
    required this.onMetronomeChanged,
    required this.onClose,
  });

  final PracticeMode mode;
  final ValueChanged<PracticeMode> onModeChanged;
  final Hand hand;
  final ValueChanged<Hand> onHandChanged;
  final ScoreSize size;
  final ValueChanged<ScoreSize> onSizeChanged;
  final int tempoPercent;
  final ValueChanged<int> onTempoChanged;
  final bool repeatAB;
  final ValueChanged<bool> onRepeatABChanged;
  final bool metronome;
  final ValueChanged<bool> onMetronomeChanged;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.zt.colors.surface,
      elevation: 8,
      child: SafeArea(
        left: false,
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: context.zt.space.l,
            vertical: context.zt.space.m,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Opções de estudo', style: context.zt.text.bodyStrong),
                  IconButton(
                    onPressed: onClose,
                    tooltip: 'Fechar',
                    icon: Icon(
                      Icons.close,
                      color: context.zt.colors.ink,
                      size: 20,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const ZGap(ZSpace.xs),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Section(
                        label: 'MODO',
                        child: Segmented<PracticeMode>(
                          value: mode,
                          options: PracticeMode.values,
                          labelOf: (m) => m.label,
                          onChanged: onModeChanged,
                        ),
                      ),
                      const ZGap(ZSpace.m),
                      _Section(
                        label: 'MÃO',
                        child: Segmented<Hand>(
                          value: hand,
                          options: Hand.values,
                          labelOf: (h) => h.label,
                          onChanged: onHandChanged,
                        ),
                      ),
                      const ZGap(ZSpace.m),
                      _Section(
                        label: 'TAMANHO DA PARTITURA',
                        child: Segmented<ScoreSize>(
                          value: size,
                          options: ScoreSize.values,
                          labelOf: (s) => s.label,
                          onChanged: onSizeChanged,
                        ),
                      ),
                      const ZGap(ZSpace.s),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ANDAMENTO',
                            style: context.zt.text.label.copyWith(
                              color: context.zt.colors.inkCaption,
                              letterSpacing: 0.06,
                            ),
                          ),
                          Text(
                            '$tempoPercent%',
                            style: context.zt.text.caption,
                          ),
                        ],
                      ),
                      Slider(
                        value: tempoPercent.toDouble(),
                        min: 25,
                        max: 150,
                        onChanged: (v) => onTempoChanged(v.round()),
                      ),
                      const ZGap(ZSpace.xs),
                      _ToggleRow(
                        label: 'Repetir A-B',
                        value: repeatAB,
                        onChanged: onRepeatABChanged,
                      ),
                      _ToggleRow(
                        label: 'Metrônomo',
                        value: metronome,
                        onChanged: onMetronomeChanged,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ZGap(ZSpace.xxs),
        Text(
          label,
          style: context.zt.text.label.copyWith(
            color: context.zt.colors.inkCaption,
            letterSpacing: 0.06,
          ),
        ),
        const ZGap(ZSpace.xs),
        child,
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.zt.text.caption.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
