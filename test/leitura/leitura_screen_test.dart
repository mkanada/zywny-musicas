import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zywny/app/home/score_home_page.dart';
import 'package:zywny/app/leitura/leitura_screen.dart';
import 'package:zywny_clock/zywny_clock.dart';
import 'package:zywny_comum/leitura/music_reading/music_reading.dart';
import 'package:zywny_comum/leitura/music_track/music_song_screen.dart';
import 'package:zywny_comum/ui/theme.dart';

import '../support/score_page_fakes.dart';
import 'leitura_fakes.dart';

void main() {
  setUp(instalarPlataformasFalsas);

  /// Abre a tela sobre [medir] por cima de outra; [volta] recebe o que a rota devolve.
  Future<void> abrir(
    WidgetTester tester,
    Future<List<MusicSummary>> Function() medir, {
    void Function(bool?)? volta,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final r = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => LeituraScreen(
                    titulo: '13 · Hino',
                    criarCubit: () => cubitFalso(medir),
                  ),
                ),
              );
              volta?.call(r);
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('mede com a espera na tela e depois mostra a trilha', (
    tester,
  ) async {
    final medida = Completer<List<MusicSummary>>();
    await abrir(tester, () => medida.future);
    expect(find.text('13 · Hino'), findsOneWidget);
    expect(find.text('Preparando a música…'), findsOneWidget);

    medida.complete([resumo()]);
    await tester.pump();
    await tester.pump();
    expect(find.byType(MusicSongScreen), findsOneWidget);
    expect(find.text('Santo, Santo!'), findsOneWidget);
  });

  testWidgets('a música recusada mostra o motivo, sem a trilha', (
    tester,
  ) async {
    await abrir(
      tester,
      () async => [
        resumo(recusas: [(rule: 'casas', detail: 'tem casa 1 e casa 2')]),
      ],
    );
    expect(find.textContaining('tem casa 1 e casa 2'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(MusicSongScreen), findsNothing);
  });

  testWidgets('"Escolher outra música" fecha a trilha e devolve true', (
    tester,
  ) async {
    bool? devolvido;
    await abrir(tester, () async => [resumo()], volta: (r) => devolvido = r);
    final trilha = find.byType(MusicSongScreen);
    tester.widget<MusicSongScreen>(trilha).onOtherSong!(tester.element(trilha));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(devolvido, isTrue);
    expect(find.byType(LeituraScreen), findsNothing);
  });

  testWidgets(
    'a gaveta da partitura abre a leitura, e o voltar retorna a ela',
    (tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: ScoreHomePage(
            clock: SystemClock(),
            renderer: RecordingRenderer(),
            opened: fakeOpenedPiece(),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Mais opções'));
      await tester.pump();
      final item = find.text('Leitura pela música');
      await tester.ensureVisible(item);
      await tester.pump();
      await tester.tap(item);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LeituraScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LeituraScreen), findsNothing);
      expect(find.byType(ScoreHomePage), findsOneWidget);
    },
  );
}
