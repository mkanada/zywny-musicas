// A "Leitura pela música" de uma música da biblioteca: mede a partitura com o
// Verovio (os trechos, as camadas, se ela serve) e é dono do som e da entrada MIDI
// dos exercícios dela, separados dos da tela da partitura.

import 'dart:typed_data';

import 'package:zywny/app/leitura/leitura_state.dart';
import 'package:zywny_bloc/zywny_bloc.dart';
import 'package:zywny_comum/leitura/course/deps_de_exercicio.dart';
import 'package:zywny_comum/leitura/music_track/music_catalog.dart';
import 'package:zywny_comum/leitura/music_track/music_collection_memory.dart';
import 'package:zywny_comum/leitura/music_track/music_layers_progress.dart';
import 'package:zywny_comum/leitura/music_track/music_texts.dart';
import 'package:zywny_comum/render/score_music_reader.dart';
import 'package:zywny_comum/render/score_renderer.dart';
import 'package:zywny_diag/diag_log.dart';

/// O catálogo de uma música só: o MusicXML [xml] da música [nome] da biblioteca.
MusicCatalog catalogoDaMusica({
  required String nome,
  required Uint8List xml,
}) => MusicCatalog(
  collection: MemoryMusicCollection(
    files: {'${_nomeDeArquivo(nome)}.musicxml': xml},
  ),
  reader: createScoreMusicReader(),
  renderer: createScoreRenderer(),
  // A chave da partitura avulsa: guarda só a medida da última música aberta.
  storeKey: kLooseScoreCatalogKey,
);

/// O nome sem o que um sistema de arquivos recusa (o Verovio lê de um arquivo).
String _nomeDeArquivo(String nome) =>
    nome.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();

class LeituraCubit extends Cubit<LeituraState> {
  LeituraCubit({required this.catalog, required this.exercicio})
    : super(const LeituraState());

  final MusicCatalog catalog;

  /// O som e a entrada MIDI dos exercícios; fecham com este Cubit.
  final DepsDeExercicio exercicio;

  /// A conta das camadas feitas até a comemoração.
  final MusicLayersStore camadas = MusicLayersStore();

  /// Mede a música. Termina na música medida ou no motivo de ela não servir.
  Future<void> medir() async {
    final novo = await _medir();
    if (!isClosed) emit(novo);
  }

  Future<LeituraState> _medir() async {
    try {
      final resumos = await catalog.refresh();
      final resumo = resumos.isEmpty ? null : resumos.single;
      if (resumo == null || resumo.error != null) {
        DiagLog.log('leitura', 'a música não foi lida: ${resumo?.error}');
        return const LeituraState(recusa: 'Não consegui ler esta música.');
      }
      if (!resumo.passes) {
        return LeituraState(
          recusa:
              'Esta música não serve para a leitura pela música: '
              '${musicRefusalText(resumo)}.',
        );
      }
      return LeituraState(summary: resumo);
    } on Object catch (e, st) {
      DiagLog.log('erro', 'leitura: $e\n$st');
      return const LeituraState(recusa: 'Não consegui ler esta música.');
    }
  }

  @override
  Future<void> close() {
    exercicio.dispose();
    return super.close();
  }
}
