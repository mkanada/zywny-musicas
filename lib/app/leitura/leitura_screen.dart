import 'dart:async';

import 'package:flutter/material.dart';
import 'package:zywny/app/leitura/leitura_cubit.dart';
import 'package:zywny/app/leitura/leitura_state.dart';
import 'package:zywny_bloc/zywny_bloc.dart';
import 'package:zywny_comum/diag/diag_screens.dart';
import 'package:zywny_comum/leitura/music_track/music_song_screen.dart';
import 'package:zywny_ui/zywny_ui.dart';

/// A "Leitura pela música" de uma música: enquanto mede, a espera; depois, a trilha
/// dela (camadas, trechos e etapas), ou o motivo de ela não servir.
///
/// A rota devolve `true` quando o aluno pede "Escolher outra música".
class LeituraScreen extends StatelessWidget {
  const LeituraScreen({
    super.key,
    required this.titulo,
    required this.criarCubit,
  });

  /// O nome da música, enquanto a partitura não foi lida.
  final String titulo;

  /// Monta o Cubit da tela, que é quem fecha o som e a entrada MIDI dela.
  final LeituraCubit Function() criarCubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) {
      final cubit = criarCubit();
      unawaited(cubit.medir());
      return cubit;
    },
    child: BlocBuilder<LeituraCubit, LeituraState>(
      builder: (context, state) {
        final cubit = context.read<LeituraCubit>();
        final summary = state.summary;
        return summary == null
            ? _Espera(titulo: titulo, recusa: state.recusa)
            : MusicSongScreen(
                catalog: cubit.catalog,
                summary: summary,
                deps: cubit.exercicio.deps,
                store: cubit.camadas,
                onOtherSong: (context) => Navigator.of(context).pop(true),
              );
      },
    ),
  );
}

/// A tela antes da trilha: a medida em curso, ou a [recusa].
class _Espera extends StatelessWidget {
  const _Espera({required this.titulo, required this.recusa});

  final String titulo;
  final String? recusa;

  @override
  Widget build(BuildContext context) {
    final t = context.zt;
    final recusa = this.recusa;
    return DiagScreen(
      name: 'leitura pela música',
      child: Scaffold(
        backgroundColor: t.colors.background,
        appBar: AppBar(
          backgroundColor: t.colors.panelSide,
          title: Text(
            titulo,
            style: t.text.section,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: ZSafeSides(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(t.space.xl),
              child: recusa != null
                  ? Text(
                      recusa,
                      textAlign: TextAlign.center,
                      style: t.text.body,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const ZGap(ZSpace.l),
                        Text('Preparando a música…', style: t.text.caption),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
