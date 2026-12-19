import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zywny/app/leitura/leitura_cubit.dart';
import 'package:zywny/app/leitura/leitura_state.dart';
import 'package:zywny_comum/leitura/music_reading/music_reading.dart';
import 'package:zywny_comum/leitura/music_track/music_catalog.dart';

import 'leitura_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(instalarPlataformasFalsas);

  final boa = resumo();

  blocTest<LeituraCubit, LeituraState>(
    'a música que serve vira a trilha',
    build: () => cubitFalso(() async => [boa]),
    act: (cubit) => cubit.medir(),
    expect: () => [
      isA<LeituraState>()
          .having((s) => s.summary, 'summary', same(boa))
          .having((s) => s.recusa, 'recusa', isNull)
          .having((s) => s.medindo, 'medindo', isFalse),
    ],
  );

  blocTest<LeituraCubit, LeituraState>(
    'a música recusada diz o motivo',
    build: () => cubitFalso(
      () async => [
        resumo(recusas: [(rule: 'casas', detail: 'tem casa 1 e casa 2')]),
      ],
    ),
    act: (cubit) => cubit.medir(),
    expect: () => [
      isA<LeituraState>()
          .having((s) => s.summary, 'summary', isNull)
          .having((s) => s.recusa, 'recusa', contains('casa 1 e casa 2')),
    ],
  );

  const semLer = LeituraState(recusa: 'Não consegui ler esta música.');

  blocTest<LeituraCubit, LeituraState>(
    'o erro do leitor vira o aviso',
    build: () =>
        cubitFalso(() async => [MusicSummary.error('x.musicxml', 'x', 'boom')]),
    act: (cubit) => cubit.medir(),
    expect: () => [semLer],
  );

  blocTest<LeituraCubit, LeituraState>(
    'a medida que lança vira o aviso, sem exceção',
    build: () => cubitFalso(() async => throw StateError('sem Verovio')),
    act: (cubit) => cubit.medir(),
    expect: () => [semLer],
  );

  test('a medida que termina depois de fechar a tela não emite', () async {
    final medida = Completer<List<MusicSummary>>();
    final cubit = cubitFalso(() => medida.future);
    final medindo = cubit.medir();
    await cubit.close();
    medida.complete([boa]);
    await medindo;
    expect(cubit.state, const LeituraState());
  });

  test('o catálogo tem uma música só, com nome que serve de arquivo', () async {
    final catalogo = catalogoDaMusica(
      nome: '12 · Vem? "Vem" / Já',
      xml: Uint8List.fromList([1, 2]),
    );
    final entradas = await catalogo.collection.list();
    expect(entradas.single.name, '12 · Vem   Vem    Já.musicxml');
    expect(catalogo.storeKey, kLooseScoreCatalogKey);
  });
}
