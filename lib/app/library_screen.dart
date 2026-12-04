import 'package:zywny_comum/diag/diag_screens.dart';

import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:zywny_comum/incoming/incoming_packages.dart';

import 'package:zywny_midi/midi_device_manager.dart';

import 'package:zywny_comum/midi/midi_device_picker.dart';

import 'package:zywny_music/tone_choices.dart';
import 'package:zywny_music/transposition.dart';

import 'package:zywny_comum/settings/effective_transposition.dart';
import 'package:zywny_bloc/zywny_bloc.dart';
import 'package:zywny_clock/zywny_clock.dart';
import 'package:zywny_comum/settings/settings_cubit.dart';
import 'package:zywny_comum/app/general_settings_panel.dart';
import 'package:zywny_comum/app/libraries_section.dart';
import 'package:zywny_auth/zywny_auth.dart';
import 'package:zywny_comum/settings/piece_settings.dart';
import 'package:zywny_comum/trail/trail_progress.dart';
import 'package:zywny_comum/trail/trail_progress_cubit.dart';
import 'package:zywny_comum/trail/trail_widgets.dart'
    show TrailProgressBar, trailResumeText;
import 'package:zywny_comum/ui/device_kind.dart';
import 'package:zywny_comum/ui/orientation.dart';
import 'package:zywny/app/package_install.dart';
import 'package:zywny/app/edit_piece_dialog.dart';
import 'package:zywny/app/imported_scores.dart';
import 'package:zywny/app/library_screen_cubit.dart';
import 'package:zywny/app/musicxml_import.dart';
import 'package:zywny/app/piece_metadata.dart';
import 'package:zywny/app/web_drop.dart';
import 'package:zywny/tutorial/library_tour.dart';
import 'package:zywny/tutorial/tour.dart';
import 'package:zywny/tutorial/tour_store.dart';
import 'package:zywny_ui/zywny_ui.dart';

import 'package:zywny_library/library_cubit.dart';
import 'package:zywny_library/library_keys.dart';
import 'package:zywny_library/piece.dart';
import 'package:zywny_library/piece_progress.dart';
import 'package:zywny_library/library_package.dart' show LibraryTerm;
import 'package:zywny_library/library_term_scope.dart';
import 'package:zywny_library/library_sort.dart';

/// O que a tela de partitura recebe da biblioteca ao abrir um hino.
@immutable
class OpenedPiece {
  const OpenedPiece({
    required this.piece,
    required this.scoreXml,
    required this.midiDeviceManager,
    required this.onPracticeScore,
    required this.appSettings,
    required this.pieceSettings,
    required this.onPieceSettingsChanged,
    required this.trailProgress,
    this.term = LibraryTerm.hymn,
    this.numbered = true,
    this.onChooseVersion,
  });

  /// A música aberta; na versão simplificada, a visão dela com id próprio
  /// ([Piece.simplified]).
  final Piece piece;

  /// Troca a versão (`true` = simplificada): a biblioteca guarda a escolha,
  /// fecha a partitura e a abre de novo na outra versão. `null` quando a
  /// música só tem uma.
  final ValueChanged<bool>? onChooseVersion;

  /// Como a biblioteca chama a música e se ela é numerada (B07).
  final LibraryTerm term;
  final bool numbered;

  /// O `.musicxml` do hino já descompactado, em memória.
  final Uint8List scoreXml;

  /// O mesmo gerenciador da biblioteca: o teclado conectado aqui continua
  /// conectado na partitura (e vice-versa).
  final MidiDeviceManager midiDeviceManager;

  /// Precisão (0–100) de um treino avaliado que terminou, e o tom em que foi
  /// tocado: cada tom tem a sua pontuação (fase Q).
  final PracticeScoreCallback onPracticeScore;

  /// As configurações gerais do app (som, MIDI, cores) — as mesmas que a
  /// biblioteca edita.
  final SettingsCubit appSettings;

  /// O que este hino tinha guardado (layout, andamento, mão), e para onde
  /// vai o que o usuário mudar nele.
  final PieceSettings pieceSettings;
  final ValueChanged<PieceSettings> onPieceSettingsChanged;

  /// O progresso da trilha (o mesmo da biblioteca, para a linha do hino
  /// atualizar ao voltar da partitura sem reabrir nada — J09).
  final TrailProgressCubit trailProgress;
}

/// Um treino avaliado terminou com [score] (0–100) no tom [transposition]
/// (`null` = o original).
typedef PracticeScoreCallback = void Function(
  int score,
  Transposition? transposition,
);

/// Abaixo desta altura, com a janela mais larga que alta, a biblioteca vira
/// duas colunas (um celular deitado tem ~390–430 dp).
const _kSideBySideMaxHeight = 600.0;

/// A partir desta largura, com a janela mais larga que alta (tablet deitado,
/// desktop, navegador), também: numa coluna só a lista ficava estreita no
/// meio de uma tela vazia.
const _kSideBySideMinWideWidth = 1000.0;

/// Largura máxima do corpo em duas colunas (em retrato, 720).
const _kSideBySideMaxWidth = 1000.0;

/// Largura da coluna da esquerda ("Continuar", ordenação): 37% do
/// corpo, entre estes limites. Com 300 as seis pastilhas fecham em duas
/// linhas num celular de 844 dp.
const _kShortcutsMinWidth = 264.0;
const _kShortcutsMaxWidth = 304.0;

/// Tela inicial, em retrato — artboard `CelularBiblioteca.dc.html` do
/// artefato "zywny — interface de estudo", com os hinos embutidos no lugar
/// das partituras de exemplo. Além das bibliotecas `.zywny`, importa
/// MusicXML avulso (`.musicxml`, `.mxl`) e deixa corrigir os dados de
/// qualquer música (nome, compositor…), guardados no aparelho.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.scoreBuilder,
    this.loadCatalog,
    this.loadScore,
    this.libraryStore,
    this.pickMusicXml = pickMusicXmlFile,
    this.progress,
    this.appSettings,
    this.pieceSettings,
    this.metadata,
    this.imported,
    this.trailProgress,
    this.tourStore,
    this.tourDelay = Duration.zero,
    this.incoming,
    this.incomingDelay = Duration.zero,
    this.authStore,
    required this.clock,
  });

  /// Constrói a tela de partitura do hino aberto (`ScoreHomePage`).
  final Widget Function(BuildContext context, OpenedPiece opened) scoreBuilder;

  /// Trocáveis nos testes, que não têm biblioteca instalada nem disco. Sem
  /// eles: o catálogo da biblioteca em uso e a partitura dele.
  final Future<PieceCatalog> Function()? loadCatalog;
  final Future<Uint8List> Function(Piece piece)? loadScore;
  final LibraryCubit? libraryStore;

  /// O seletor do MusicXML avulso (`.musicxml`, `.mxl`); os testes trocam
  /// por um falso.
  final PickMusicXmlFile pickMusicXml;
  final PieceProgressCubit? progress;
  final SettingsCubit? appSettings;
  final PieceSettingsStore? pieceSettings;

  /// As correções dos dados das músicas (qualquer biblioteca, mais as
  /// importadas); os testes injetam com dados.
  final PieceMetadataCubit? metadata;

  /// As partituras importadas, fora das bibliotecas; os testes injetam.
  final ImportedScoresCubit? imported;

  /// Resumos da trilha por hino (J09); os testes injetam com dados.
  final TrailProgressCubit? trailProgress;

  /// O registro do tutorial de primeiro uso (`lib/tutorial/`). `null` (os
  /// testes) é sem tutorial: o passeio nem começa sozinho.
  final TourStore? tourStore;

  /// Espera antes de começar o passeio sozinho: a abertura (splash) cobre a
  /// tela nos primeiros instantes e o cartão de boas-vindas não pode nascer
  /// por baixo dela.
  final Duration tourDelay;

  /// Os `.zywny` que o sistema entrega ao app (B11): clique duplo no
  /// gerenciador de arquivos, "Abrir com…". Cada um é instalado como se
  /// tivesse saído do "Abrir arquivo…". `null` (os testes) é sem isso.
  final IncomingPackages? incoming;

  /// Espera antes de instalar o primeiro arquivo recebido: como o passeio, não
  /// pode abrir diálogos por baixo da abertura (splash).
  final Duration incomingDelay;

  /// A sessão conectada (D02): com ela, as configurações mostram a seção
  /// "Conta" (apelido, e-mail, sair e apagar a conta).
  final AuthStore? authStore;

  /// O relógio do app (CT05f): as esperas da abertura, o passeio, as configurações
  /// e o "há quanto tempo" da lista.
  final AppClock clock;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

/// O que a tela da partitura precisa de um hino aberto: a versão tocada, a
/// partitura, as configurações e o catálogo (o nome dos termos).
typedef _OpenRequest = ({
  Piece base,
  Piece piece,
  Uint8List scoreXml,
  PieceSettings pieceSettings,
  PieceCatalog catalog,
});

class _LibraryScreenState extends State<LibraryScreen> {
  late final LibraryCubit _libraries = widget.libraryStore ?? LibraryCubit();
  late final PieceProgressCubit _progress =
      widget.progress ?? PieceProgressCubit();
  final MidiDeviceManager _midi = MidiDeviceManager(
    bluetooth: !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
  );

  /// Configurações gerais (uma só para o app inteiro, lida ao abrir) e as
  /// de cada hino (lidas quando o hino abre).
  late final SettingsCubit _settings = widget.appSettings ?? SettingsCubit();
  late final Future<void> _settingsLoaded = _settings.load();
  late final PieceSettingsStore _pieceSettings =
      widget.pieceSettings ?? PieceSettingsStore();
  late final PieceMetadataCubit _metadata =
      widget.metadata ?? PieceMetadataCubit();
  late final ImportedScoresCubit _imported =
      widget.imported ?? ImportedScoresCubit();
  late final TrailProgressCubit _trail =
      widget.trailProgress ?? TrailProgressCubit();

  /// Os botões que o tutorial aponta (as chaves dos widgets).
  final LibraryTourKeys _tourKeys = LibraryTourKeys();

  /// O estado da tela e os fluxos (abrir, importar, a fila dos `.zywny`, o
  /// passeio): ver [LibraryScreenCubit]. O catálogo é carregado por ele, a
  /// partir da biblioteca em uso; nos testes, do `loadCatalog`.
  late final LibraryScreenCubit _screen = LibraryScreenCubit(
    libraries: _libraries,
    loadCatalog: widget.loadCatalog,
    aceitaEmbutida: widget.libraryStore == null,
  );

  // Objetos do framework: é por eles que esta classe continua StatefulWidget.
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _listScroll = ScrollController();
  final GlobalKey _listKey = GlobalKey(debugLabel: 'library-list');

  @override
  void initState() {
    super.initState();
    _followDevice();
    _screen.carregarCatalogo();
    unawaited(_loadProgress());
    unawaited(_settingsLoaded);
    widget.incoming?.attach(_onIncoming);
  }

  @override
  void dispose() {
    widget.incoming?.detach(_onIncoming);
    _listScroll.dispose();
    _searchController.dispose();
    unawaited(_screen.close());
    unawaited(_midi.close());
    if (widget.progress == null) unawaited(_progress.close());
    if (widget.libraryStore == null) unawaited(_libraries.close());
    if (widget.trailProgress == null) unawaited(_trail.close());
    if (widget.metadata == null) unawaited(_metadata.close());
    if (widget.imported == null) unawaited(_imported.close());
    if (widget.appSettings == null) _settings.close();
    super.dispose();
  }

  /// A biblioteca segue a posição do celular ([kFollowDeviceOrientations]);
  /// a partitura do hino trava em paisagem e aqui solta de novo quando
  /// fecha. No desktop isto não vale nada.
  void _followDevice() {
    unawaited(SystemChrome.setPreferredOrientations(kFollowDeviceOrientations));
    // A biblioteca mostra a barra de status (a partitura a esconde, U10).
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }

  /// Gerencia as bibliotecas (a lista, com remover): a seleção da em uso só
  /// aparece com mais de uma instalada. Ao fechar, a biblioteca acompanha o
  /// que ficou em uso.
  Future<void> _openLibraries() async {
    await _libraries.load();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bibliotecas'),
        // Largura fixa do diálogo (400): sem degrau na escala para ela.
        content: SizedBox(
          width: 400,
          child: LibrariesSection(store: _libraries),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
    // A troca (ou remoção) feita no diálogo reflete ao fechar; a instalação
    // já recarregou por conta própria.
    if (mounted && _screen.bibliotecaMudou()) _reloadCatalog();
  }

  /// Os arquivos soltos na página (só Web): entram na mesma fila dos que o
  /// sistema entrega (B11) — um por vez, com os mesmos diálogos.
  void _onWebFiles(List<({String name, Uint8List bytes})> files) {
    for (final file in files) {
      final bytes = file.bytes;
      _screen.enfileirarPacote(
        IncomingPackage(name: file.name, read: () async => bytes),
      );
    }
    if (!_screen.drenando) unawaited(_drainIncoming());
  }

  /// Corrige os dados de [piece] (nome, compositor, letrista, título
  /// original): vale para qualquer música, de biblioteca ou importada. Só o
  /// que difere do pacote é guardado; "Restaurar" volta ao original.
  Future<void> _editPiece(Piece piece) async {
    final isImported = piece.libraryId == kImportedLibraryId;
    final initial = _metadata.get(piece.libraryId, piece.id);
    final result = await showEditPieceDialog(
      context,
      base: piece,
      saved: initial,
      canDelete: isImported,
    );
    if (result == null || !mounted) return;
    if (result.deleted && isImported) {
      await _imported.remove(piece.id);
      await _metadata.clear(piece.libraryId, piece.id);
      return;
    }
    if (result.meta.isEmpty) {
      if (initial != null && !initial.isEmpty) {
        await _metadata.clear(piece.libraryId, piece.id);
      }
      return;
    }
    await _metadata.save(piece.libraryId, piece.id, result.meta);
  }

  /// Escolhe um MusicXML (`.musicxml`, `.mxl`), confere que é uma partitura,
  /// confirma os dados com a pessoa e abre. A importada entra na lista e
  /// fica no aparelho.
  /// O aviso de que o arquivo escolhido não é uma partitura que se abre.
  Future<void> _showFormatError(String message) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Não deu para abrir'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );

  /// Guarda a partitura importada. `null` (com um aviso) se ela não se guarda.
  Future<ImportedScore?> _storeImported(ParsedMusicXml parsed) async {
    try {
      return await _imported.add(
        fileName: parsed.fileName,
        scoreXml: parsed.scoreXml,
        fifths: parsed.fifths,
      );
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Não deu para guardar: $e')));
      }
      return null;
    }
  }

  Future<void> _importMusicXml() async {
    if (!_screen.iniciarImportacao()) return;
    try {
      final picked = await widget.pickMusicXml();
      if (picked == null || !mounted) return;
      final ParsedMusicXml parsed;
      try {
        parsed = parseMusicXml(picked.name, picked.bytes);
      } on MusicXmlFormatException catch (e) {
        if (!mounted) return;
        await _showFormatError(e.message);
        return;
      }
      // A base sem dados (só o nome do arquivo) e o que veio do arquivo para
      // confirmar (e corrigir) antes de abrir. O diálogo devolve só o que
      // difere da base — sem título no XML, vale o nome do arquivo.
      final draft = ImportedScore(
        id: '',
        fileName: parsed.fileName,
        fifths: parsed.fifths,
      ).toPiece(null);
      if (!mounted) return;
      final result = await showEditPieceDialog(
        context,
        base: draft,
        saved: PieceMetadata(
          title: parsed.title,
          composer: parsed.composer,
          lyricist: parsed.lyricist,
        ),
      );
      if (result == null || result.deleted || !mounted) return;
      final score = await _storeImported(parsed);
      if (score == null) return;
      if (!result.meta.isEmpty) {
        await _metadata.save(kImportedLibraryId, score.id, result.meta);
      }
      if (!mounted) return;
      await _open(score.toPiece(_metadata.get(kImportedLibraryId, score.id)));
    } finally {
      _screen.terminarImportacao();
    }
  }

  void _onIncoming(IncomingPackage package) {
    _screen.enfileirarPacote(package);
    if (!_screen.drenando) unawaited(_drainIncoming());
  }

  /// B11: instala, um a um, os `.zywny` que o sistema entregou. Se deu certo,
  /// volta à biblioteca (fecha a partitura ou as configurações que estiverem
  /// por cima): é lá que o resultado aparece.
  Future<void> _drainIncoming() async {
    _screen.iniciarDrenagem();
    try {
      // O store precisa ter lido o que já está instalado, senão um pacote
      // que já existe seria gravado sem perguntar se substitui.
      await WidgetsBinding.instance.endOfFrame;
      await _screen.aguardarCatalogo().then<void>(
        (_) {},
        onError: (Object _) {},
      );
      // Só na primeira vez: a fila começa depois da espera da abertura.
      if (_screen.marcarPacotePronto() &&
          widget.incomingDelay > Duration.zero) {
        await widget.clock.wait(widget.incomingDelay);
      }
      while (!_screen.filaVazia) {
        if (!mounted) return;
        final installed = await installIncomingPackage(
          context,
          _libraries,
          _screen.proximoPacote(),
        );
        if (installed == null || !mounted) continue;
        _reloadCatalog();
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } finally {
      _screen.terminarDrenagem();
    }
    if (mounted) unawaited(_maybeStartTour());
  }

  /// O tom em que [piece] abre agora (fase Q): a escolha que a música tem
  /// (guardada junto do progresso) ou, sem escolha, a chave geral. É o tom
  /// cujo progresso a biblioteca mostra.
  Transposition? _toneInUse(Piece piece) => effectiveTransposition(
    piece,
    PieceSettings(transpose: _progress.state.transposeChoice(piece.id)),
    _settings,
  );

  PieceProgress? _progressOf(Piece piece) =>
      _progress.state.forTone(piece.id, _toneInUse(piece));

  TrailProgress _trailOf(Piece piece) =>
      _trail[progressIdFor(piece.id, _toneInUse(piece))];

  /// As peças para a lista: as importadas primeiro, depois as da biblioteca
  /// em uso — todas com as correções da pessoa aplicadas. Os ids não mudam,
  /// então progresso, trilha e ajustes continuam valendo.
  List<Piece> _effectivePieces(PieceCatalog catalog) {
    final libId = catalog.libraryId ?? '';
    return [
      for (final s in _imported.scores)
        s.toPiece(_metadata.get(kImportedLibraryId, s.id)),
      ..._metadata.applyAll(libId, catalog.pieces),
    ];
  }

  /// Lê a trilha dos tons que passaram a estar em uso (a chave geral mudou, ou
  /// a música foi aberta noutro tom) — só as que ainda não foram lidas.
  Future<void> _syncTrails() async {
    try {
      final catalog = await _screen.aguardarCatalogo();
      final pieces = _effectivePieces(catalog);
      await _trail.loadMissing([
        for (final p in pieces) progressIdFor(p.id, _toneInUse(p)),
      ]);
    } on Object {
      // Catálogo com erro: a tela já mostra o erro.
    }
  }

  /// Lê o progresso e a trilha da biblioteca do catálogo (e das importadas).
  Future<void> _loadProgress() async {
    try {
      // As importadas vivem fora das bibliotecas: entram na lista antes das
      // correções serem lidas.
      await _imported.load();
      final catalog = await _screen.aguardarCatalogo();
      // Uma ordem que a biblioteca nova não tem (o número, nos clássicos)
      // cai na padrão dela.
      if (mounted && !catalog.numbered) _screen.tirarOrdemPorNumero();
      await _metadata.load(catalog.libraryId ?? '', [
        for (final p in catalog.pieces) p.id,
      ]);
      await _metadata.load(kImportedLibraryId, [
        for (final s in _imported.scores) s.id,
      ]);
      final id = catalog.libraryId;
      if (id != null) {
        await _progress.load(id);
        // O tom em uso depende da chave geral: as configurações primeiro.
        await _settingsLoaded;
        await _trail.load([
          for (final p in _effectivePieces(catalog))
            progressIdFor(p.id, _toneInUse(p)),
        ], id);
      }
    } on Object {
      // Catálogo com erro: a tela já mostra o erro.
    }
    if (mounted) _screen.marcarProgressoCarregado();
    unawaited(_maybeStartTour());
  }

  /// Primeiro uso: com a lista e os cursos na tela, mostra o passeio, uma vez.
  Future<void> _maybeStartTour() async {
    final store = widget.tourStore;
    // Um arquivo recebido na fila ou sendo instalado: os diálogos dele não
    // dividem a tela com o passeio.
    if (store == null || _screen.passeioVerificado) return;
    if (_screen.ocupadoComPacote) return;
    _screen.marcarPasseioVerificado();
    try {
      await _screen.aguardarCatalogo();
    } on Object {
      return; // Sem catálogo não há o que mostrar: a tela já diz o erro.
    }
    if (await store.seen(TourId.library)) return;
    if (!_screen.esperouSplash && widget.tourDelay > Duration.zero) {
      await widget.clock.wait(widget.tourDelay);
    }
    _screen.marcarEsperouSplash();
    if (!mounted) return;
    // O arquivo recebido pode ter chegado durante a espera (o Android copia o
    // conteúdo antes de avisar): o passeio cede a vez e recomeça quando a fila
    // esvazia, em [_drainIncoming].
    if (_screen.ocupadoComPacote) {
      _screen.desmarcarPasseioVerificado();
      return;
    }
    await _runTour();
  }

  /// O passeio pela biblioteca, sob demanda ("Rever o tutorial") ou no
  /// primeiro uso. Marca como visto ao fim, de qualquer jeito que termine.
  Future<void> _runTour() async {
    final store = widget.tourStore;
    if (store == null || ModalRoute.of(context)?.isCurrent != true) return;
    final catalog = await _screen.aguardarCatalogo().then<PieceCatalog?>(
      (c) => c,
      onError: (Object _) => null,
    );
    if (!mounted || catalog == null) return;
    // Um quadro para a lista, os cartões e os botões estarem montados.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final end = await showTour(
      context,
      libraryTourSteps(_tourKeys, (
        term: catalog.term,
        numbered: catalog.numbered,
        hasLibrary: catalog.hasLibrary,
      )),
      clock: widget.clock,
    );
    if (end != null) await store.markSeen(TourId.library);
  }

  /// Abre [base] na versão que a pessoa deixou nela (a completa, se nunca
  /// escolheu). Trocar de versão na partitura volta aqui já na outra. As
  /// importadas abrem do aparelho, fora das bibliotecas.
  Future<void> _open(Piece base) async {
    if (!_screen.iniciarAbertura()) return;
    bool? reopenSimplified;
    try {
      final catalog = await _screen.aguardarCatalogo();
      final simplified =
          base.hasSimplified &&
          await _pieceSettings.loadSimplified(base.libraryId, base.id);
      final piece = simplified ? base.asSimplified() : base;
      final scoreXml = await _loadOpenedScore(base, catalog, simplified);
      final pieceSettings = await _pieceSettings.load(
        piece.libraryId,
        piece.id,
      );
      await _settingsLoaded;
      if (!mounted) return;
      _markOpened(base, simplified, pieceSettings);
      final request = (
        base: base,
        piece: piece,
        scoreXml: scoreXml,
        pieceSettings: pieceSettings,
        catalog: catalog,
      );
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => widget.scoreBuilder(
            context,
            _openedPiece(request, context, (toSimplified) {
              reopenSimplified = toSimplified;
            }),
          ),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não deu para abrir "${base.title}": $e')),
      );
    } finally {
      _screen.terminarAbertura();
      if (mounted) {
        _followDevice();
        unawaited(_syncTrails());
        if (reopenSimplified != null) unawaited(_open(base));
      }
    }
  }

  /// Marca o hino como aberto. A lista e o "Continuar" conhecem a música, não a
  /// versão: o tom que vale é o da versão aberta.
  void _markOpened(Piece base, bool simplified, PieceSettings pieceSettings) {
    unawaited(
      _progress.markOpened(
        base.id,
        transpose: simplified
            ? _progress.state[base.id]?.transpose
            : pieceSettings.transpose,
      ),
    );
  }

  /// A partitura (o XML) de [base], ou da versão simplificada se [simplified].
  Future<Uint8List> _loadOpenedScore(
    Piece base,
    PieceCatalog catalog,
    bool simplified,
  ) async {
    if (base.libraryId == kImportedLibraryId) {
      final bytes =
          await (widget.loadScore?.call(base) ?? _imported.loadScore(base.id));
      if (bytes == null) {
        throw StateError(
          'a partitura importada não foi encontrada no aparelho',
        );
      }
      return bytes;
    }
    if (simplified) return catalog.loadScore(base, simplified: true);
    return (widget.loadScore ?? catalog.loadScore)(base);
  }

  /// O [OpenedPiece] que a tela da partitura recebe: a versão, a partitura, o
  /// som e as configurações do hino. [onChoose] recebe a versão escolhida
  /// pela tela (e fecha a partitura para abrir a outra).
  OpenedPiece _openedPiece(
    _OpenRequest request,
    BuildContext context,
    void Function(bool toSimplified) onChoose,
  ) {
    final piece = request.piece;
    final base = request.base;
    return OpenedPiece(
      piece: piece,
      scoreXml: request.scoreXml,
      midiDeviceManager: _midi,
      onPracticeScore: (score, transposition) => unawaited(
        _progress.recordScore(progressIdFor(piece.id, transposition), score),
      ),
      appSettings: _settings,
      pieceSettings: request.pieceSettings,
      onPieceSettingsChanged: (changed) {
        unawaited(_pieceSettings.save(piece.libraryId, piece.id, changed));
        unawaited(_progress.setTranspose(piece.id, changed.transpose));
      },
      trailProgress: _trail,
      term: request.catalog.term,
      numbered: request.catalog.numbered,
      onChooseVersion: base.hasSimplified
          ? (toSimplified) {
              onChoose(toSimplified);
              unawaited(
                _pieceSettings.saveSimplified(
                  base.libraryId,
                  base.id,
                  toSimplified,
                ),
              );
              Navigator.of(context).pop();
            }
          : null,
    );
  }

  /// Som, teclado MIDI e cores — o que vale para todos os hinos. (O que é
  /// de um hino só é mexido com ele aberto.)
  Future<void> _openSettings() async {
    await _libraries.load();
    _screen.garantirBibliotecaMostrada();
    final term = await _screen.aguardarCatalogo().then(
      (c) => c.term,
      onError: (Object _) => LibraryTerm.hymn,
    );
    if (!mounted) return;
    var replayTour = false;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LibraryTermScope(
          term: term,
          child: GeneralSettingsScreen(
            settings: _settings,
            midiDeviceManager: _midi,
            clock: widget.clock,
            authStore: widget.authStore,
            onTutorial: widget.tourStore == null
                ? null
                : () {
                    replayTour = true;
                    Navigator.of(context).pop();
                  },
          ),
        ),
      ),
    );
    // Ao fechar o painel, a lista acompanha a biblioteca que ficou em uso
    // (trocada, substituída, instalada ou removida).
    if (mounted && _screen.bibliotecaMudou()) {
      _reloadCatalog();
    } else if (mounted) {
      // A chave "abrir já sem acidentes" pode ter mudado o tom em uso.
      unawaited(_syncTrails());
    }
    if (mounted && replayTour) await _runTour();
  }

  /// Pede o catálogo de novo (troca ou instalação de biblioteca) e relê o
  /// progresso dele.
  void _reloadCatalog() {
    _screen.carregarCatalogo();
    unawaited(_loadProgress());
  }

  @override
  Widget build(BuildContext context) =>
      DiagScreen(name: 'biblioteca', child: _buildLibrary(context));

  Widget _buildLibrary(BuildContext context) {
    final t = context.zt;
    return Scaffold(
      backgroundColor: t.colors.card,
      // Fundo claro: ícones escuros na barra de status.
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        // Na Web, soltar um `.zywny` na página instala (fora dela, o seletor
        // do botão "Instalar biblioteca" e o "Abrir com…" do sistema).
        child: WebDropZone(
          onFiles: _onWebFiles,
          // A tela se refaz quando muda a ordem, a busca, as pastilhas ou o
          // catálogo pedido de novo.
          child: BlocBuilder<LibraryScreenCubit, LibraryScreenState>(
            bloc: _screen,
            builder: (context, _) => _body(),
          ),
        ),
      ),
    );
  }

  /// Celular deitado: a janela é mais larga que alta e baixa. Aí o topo
  /// empilhado (título, cursos, busca, "Continuar", ordenação) ocupava a
  /// altura inteira e a lista ficava com zero (O1); a biblioteca passa a duas
  /// colunas. Numa janela deitada e larga (tablet, desktop) também: a mesma
  /// arrumação aproveita a largura. Lê a janela, e não o corpo: com o teclado
  /// virtual aberto o corpo encolhe, e um celular em pé não pode trocar de
  /// arranjo no meio da busca.
  static bool _sideBySide(Size window) =>
      window.width > window.height &&
      (window.height < _kSideBySideMaxHeight ||
          window.width >= _kSideBySideMinWideWidth);

  Widget _body() {
    final sideBySide = _sideBySide(MediaQuery.sizeOf(context));
    final t = context.zt;
    return SizedBox.expand(
      child: SafeArea(
        bottom: false,
        child: Center(
          // Numa janela larga (desktop) a lista não se esparrama: fica na
          // medida de leitura de um celular deitado (e, em duas colunas, de
          // um celular deitado com folga).
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: sideBySide
                  ? _kSideBySideMaxWidth
                  : t.layout.maxContentWidth,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(t.space.l, t.space.m, t.space.l, 0),
              child: _listas(_screen.state.catalogo, sideBySide),
            ),
          ),
        ),
      ),
    );
  }

  /// A tela se refaz a cada mudança de um dos estados que ela mostra (ajustes,
  /// bibliotecas, progresso, metadados, partituras importadas e trilha). Cada
  /// um é um `BlocBuilder` aninhado: o corpo não lê nenhum deles direto.
  Widget _listas(
    CatalogoEstado catalogo,
    bool sideBySide,
  ) => BlocBuilder<SettingsCubit, SettingsState>(
    bloc: _settings,
    builder: (context, _) => BlocBuilder<LibraryCubit, LibraryState>(
      bloc: _libraries,
      builder: (context, _) =>
          BlocBuilder<PieceProgressCubit, PieceProgressState>(
            bloc: _progress,
            builder: (context, _) =>
                BlocBuilder<PieceMetadataCubit, PieceMetadataState>(
                  bloc: _metadata,
                  builder: (context, _) =>
                      BlocBuilder<ImportedScoresCubit, ImportedScoresState>(
                        bloc: _imported,
                        builder: (context, _) =>
                            BlocBuilder<TrailProgressCubit, TrailProgressState>(
                              bloc: _trail,
                              builder: (context, _) => sideBySide
                                  ? _contentSideBySide(catalogo)
                                  : _content(catalogo),
                            ),
                      ),
                ),
          ),
    ),
  );

  Widget _content(CatalogoEstado catalogo) {
    final catalog = catalogo.pronto;
    final catalogError = catalogo.falhou;
    // Sem biblioteca, só o cartão de instalar — a menos que já haja
    // importadas para mostrar.
    final noLibrary =
        catalog != null && !catalog.hasLibrary && _imported.scores.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(catalog),
        const ZGap(ZSpace.m),
        Expanded(
          child: noLibrary
              ? _noLibraryCard()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (catalog == null)
                      Expanded(child: _catalogWaiting(catalogError))
                    else ...[
                      _searchField(catalog.numbered),
                      const ZGap(ZSpace.m),
                      if (_continuing(_effectivePieces(catalog))
                          case final piece?) ...[
                        _continueCard(piece, catalog.term),
                        const ZGap(ZSpace.m),
                      ] else if (_screen.state.progressoCarregado) ...[
                        // Primeiro uso: o mesmo lugar do "Continuar" diz por onde começar.
                        _startCard(catalog.term),
                        const ZGap(ZSpace.m),
                      ],
                      _sortChips(catalog.numbered),
                      const ZGap(ZSpace.xs),
                      Expanded(child: _list(catalog)),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  /// A biblioteca em duas colunas, para o celular deitado: à esquerda o
  /// título e os atalhos ("Continuar" ou "Comece por aqui", ordenação), que
  /// rolam se a fonte for grande; à direita a busca, com engrenagem e teclado
  /// no canto, e a lista na altura inteira. A lista nunca divide a altura com
  /// o topo, então não há como zerá-la.
  Widget _contentSideBySide(CatalogoEstado catalogo) {
    final catalog = catalogo.pronto;
    final noLibrary =
        catalog != null && !catalog.hasLibrary && _imported.scores.isEmpty;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, box) => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: (box.maxWidth * 0.37).clamp(
              _kShortcutsMinWidth,
              _kShortcutsMaxWidth,
            ),
            child: _shortcutsColumn(catalog, noLibrary, bottomInset),
          ),
          const ZGap.horizontal(ZSpace.l),
          Expanded(child: _listColumn(catalog, noLibrary, catalogo.falhou)),
        ],
      ),
    );
  }

  /// A coluna da esquerda, lado a lado: o título, o "Continuar" (ou o
  /// "Começe por aqui") e a ordenação. [bottomInset] é a folga do aparelho.
  Widget _shortcutsColumn(
    PieceCatalog? catalog,
    bool noLibrary,
    double bottomInset,
  ) => SingleChildScrollView(
    padding: EdgeInsets.only(bottom: bottomInset),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Da altura da barra da direita: os dois topos alinham.
        SizedBox(
          height: context.zt.layout.minTouchTarget,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _headerTitle(catalog),
          ),
        ),
        const ZGap(ZSpace.m),
        if (!noLibrary && catalog != null) ...[
          if (_continuing(_effectivePieces(catalog)) case final piece?) ...[
            _continueCard(piece, catalog.term),
            const ZGap(ZSpace.m),
          ] else if (_screen.state.progressoCarregado) ...[
            _startCard(catalog.term),
            const ZGap(ZSpace.m),
          ],
          _sortChips(catalog.numbered, wrapped: true),
        ],
      ],
    ),
  );

  /// A coluna da direita, lado a lado: a busca e as ações, e embaixo a lista
  /// (ou o cartão de instalar, ou a espera pelo catálogo).
  Widget _listColumn(PieceCatalog? catalog, bool noLibrary, bool catalogError) {
    final t = context.zt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (catalog != null && !noLibrary)
              Expanded(child: _searchField(catalog.numbered))
            else
              const Spacer(),
            const ZGap.horizontal(ZSpace.xs),
            ..._headerActions(),
          ],
        ),
        const ZGap(ZSpace.xs),
        Expanded(
          child: noLibrary
              // No alto, na linha da busca: o xs é a folga a mais
              // sob o título, à esquerda.
              ? SingleChildScrollView(
                  padding: EdgeInsets.only(top: t.space.xs),
                  child: _installCard(),
                )
              : catalog == null
              ? _catalogWaiting(catalogError)
              : _list(catalog),
        ),
      ],
    );
  }

  /// O catálogo ainda abre (roda) ou não abriu (erro).
  Widget _catalogWaiting(bool error) {
    final t = context.zt;
    return Center(
      child: error
          ? Text(
              'Não consegui abrir a biblioteca.\n'
              'Instale-a de novo pelas configurações.',
              textAlign: TextAlign.center,
              style: t.text.caption,
            )
          : const CircularProgressIndicator(),
    );
  }

  /// Sem nenhuma biblioteca (primeiro uso, ou depois de remover a última): o
  /// cartão de instalar. Nenhuma palavra sobre onde baixar (D-BIB-DIST).
  Widget _noLibraryCard() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [_installCard()],
        ),
      ),
    );
  }

  Widget _installCard() {
    final t = context.zt;
    return Container(
      key: _tourKeys.install,
      padding: EdgeInsets.fromLTRB(
        t.space.xl,
        t.space.xl,
        t.space.xl,
        t.space.l,
      ),
      decoration: BoxDecoration(
        color: t.colors.surface,
        borderRadius: BorderRadius.circular(t.radius.m),
        border: Border.all(color: t.colors.borderSoft),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Instale uma biblioteca de músicas',
            textAlign: TextAlign.center,
            style: t.text.title,
          ),
          const ZGap(ZSpace.s),
          Text(
            kIsWeb
                ? 'O zywny não traz músicas. Elas chegam em bibliotecas: '
                      'arquivos .zywny. Arraste um para esta página.'
                : 'O zywny não traz músicas. Elas chegam em bibliotecas: '
                      'arquivos .zywny. No gerenciador de arquivos, toque no '
                      'arquivo e escolha “Abrir com” → zywny.',
            textAlign: TextAlign.center,
            style: t.text.caption.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }

  Piece? _continuing(List<Piece> pieces) {
    final id = _progress.state.lastOpenedId;
    if (id == null) return null;
    for (final h in pieces) {
      if (h.id == id) return h;
    }
    return null;
  }

  Widget _header(PieceCatalog? catalog) {
    return Row(
      children: [
        Expanded(child: _headerTitle(catalog)),
        ..._headerActions(),
      ],
    );
  }

  /// Nome e contagem numa linha só: um nome comprido de biblioteca corta a
  /// contagem primeiro, depois a si mesmo — nunca estoura.
  Widget _headerTitle(PieceCatalog? catalog) {
    final t = context.zt;
    final title = switch (catalog) {
      final c? when c.hasLibrary => c.libraryName,
      _ => 'Músicas',
    };
    final count = catalog == null || !catalog.hasLibrary
        ? ''
        : catalog.term.count(catalog.pieces.length);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: title, style: t.text.display),
          if (count.isNotEmpty)
            TextSpan(text: '  $count', style: t.text.caption),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// Bibliotecas, MusicXML, engrenagem e teclado juntos, no canto. O
  /// `.zywny` não se instala por aqui: ele chega pelo "Abrir com…" do
  /// sistema (ou, na web, solto na página). A troca de biblioteca só aparece
  /// com mais de uma instalada; com uma só, o diálogo informa.
  List<Widget> _headerActions() {
    final t = context.zt;
    return [
      IconButton(
        tooltip: 'Bibliotecas…',
        onPressed: () => unawaited(_openLibraries()),
        color: t.colors.iconQuiet,
        icon: const Icon(Icons.library_books_outlined),
      ),
      IconButton(
        tooltip: 'Importar MusicXML…',
        onPressed: () => unawaited(_importMusicXml()),
        color: t.colors.iconQuiet,
        icon: const Icon(Icons.audio_file_outlined),
      ),
      IconButton(
        key: _tourKeys.settings,
        tooltip: 'Configurações gerais',
        onPressed: () => unawaited(_openSettings()),
        color: t.colors.iconQuiet,
        icon: const Icon(Icons.settings_outlined),
      ),
      MidiStatusPill(key: _tourKeys.keyboard, deviceManager: _midi),
    ];
  }

  Widget _searchField(bool numbered) {
    final t = context.zt;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(t.radius.m),
      borderSide: BorderSide(color: color),
    );
    // Altura fixa do campo de busca (44): sem degrau na escala para ela.
    return SizedBox(
      key: _tourKeys.search,
      height: 44,
      child: TextField(
        controller: _searchController,
        onChanged: _screen.mudarBusca,
        textInputAction: TextInputAction.search,
        style: t.text.body,
        decoration: InputDecoration(
          isDense: true,
          hintText: numbered
              ? 'Buscar número, título ou autor'
              : 'Buscar título ou autor',
          hintStyle: t.text.caption,
          prefixIcon: Icon(Icons.search, color: t.colors.inkCaption, size: 20),
          suffixIcon: _screen.state.busca.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Limpar a busca',
                  onPressed: _clearSearch,
                  iconSize: 18,
                  color: t.colors.inkCaption,
                  icon: const Icon(Icons.close),
                ),
          filled: true,
          fillColor: t.colors.surface,
          contentPadding: EdgeInsets.symmetric(vertical: t.space.m),
          border: border(t.colors.border),
          enabledBorder: border(t.colors.border),
          focusedBorder: border(t.colors.accent),
        ),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    _screen.limparBusca();
  }

  Widget _continueCard(Piece piece, LibraryTerm term) {
    final t = context.zt;
    final progress = _progressOf(piece);
    final trail = _trailOf(piece);
    final started = trail.total > 0;
    // A etapa em que parou, numa linha própria; o resto, menor, embaixo.
    final resume = trail.resume;
    final stage = resume == null ? null : trailResumeText(resume);
    final details = [
      if (piece.number != null)
        '${term.singularCapitalized} ${piece.number}'
      else
        piece.composer,
      if (progress?.lastOpened case final at?)
        whenStudied(at, widget.clock.now()),
      if (progress?.bestScore case final score?) 'melhor $score%',
    ].join(' · ');
    return Container(
      key: _tourKeys.start,
      padding: EdgeInsets.fromLTRB(t.space.l, t.space.m, t.space.m, t.space.m),
      decoration: BoxDecoration(
        color: t.colors.surface,
        borderRadius: BorderRadius.circular(t.radius.m),
        border: Border.all(color: t.colors.borderSoft),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _continueTexts(piece, stage, details)),
              const ZGap.horizontal(ZSpace.l),
              _continueButton(piece),
            ],
          ),
          // O progresso do hino na base do cartão.
          if (started) ...[const ZGap(ZSpace.s), _continueProgress(trail)],
        ],
      ),
    );
  }

  /// As linhas do cartão "Continuar": o rótulo, o título, a etapa (se há uma)
  /// e os detalhes.
  Widget _continueTexts(Piece piece, String? stage, String details) {
    final t = context.zt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'CONTINUAR',
          style: t.text.captionSmall.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.7,
            color: t.colors.accent,
          ),
        ),
        const ZGap(ZSpace.xxs),
        Text(
          piece.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.text.bodyStrong,
        ),
        if (stage != null)
          Text(
            stage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.text.caption.copyWith(color: t.colors.ink),
          ),
        Text(
          details,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.text.captionSmall,
        ),
      ],
    );
  }

  /// O botão redondo que abre o hino onde ele parou.
  Widget _continueButton(Piece piece) {
    final t = context.zt;
    return Tooltip(
      message: 'Continuar estudo',
      child: Material(
        color: t.colors.accent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => unawaited(_open(piece)),
          child: SizedBox(
            width: t.layout.minTouchTarget,
            height: t.layout.minTouchTarget,
            child: Icon(Icons.play_arrow, color: t.colors.onAccent, size: 24),
          ),
        ),
      ),
    );
  }

  /// A barra do progresso da trilha do hino (o que já passou e o pulado).
  Widget _continueProgress(TrailProgress trail) => TrailProgressBar(
    done: trail.finalApproved ? trail.total : trail.done,
    skipped: trail.finalApproved ? 0 : trail.skipped,
    total: trail.total,
    height: 5,
  );

  void _updateMoreChips(ScrollMetrics metrics) {
    final more = metrics.extentAfter > 1;
    if (more == _screen.state.pastilhasAlem) return;
    // As notificações chegam durante o layout: o redesenho espera o quadro.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && more != _screen.state.pastilhasAlem) {
        _screen.definirPastilhasAlem(more);
      }
    });
  }

  /// Cartão de primeiro uso (U16): no lugar do "Continuar" enquanto nenhum
  /// hino foi aberto. Não bloqueia nada e some sozinho no primeiro hino.
  Widget _startCard(LibraryTerm term) {
    final t = context.zt;
    return Container(
      key: _tourKeys.start,
      padding: EdgeInsets.fromLTRB(t.space.l, t.space.m, t.space.m, t.space.m),
      decoration: BoxDecoration(
        color: t.colors.surface,
        borderRadius: BorderRadius.circular(t.radius.m),
        border: Border.all(color: t.colors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'COMECE POR AQUI',
            style: t.text.captionSmall.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: t.colors.accent,
            ),
          ),
          const ZGap(ZSpace.xxs),
          Text(
            'Escolha ${term.um} ${term.singular} para começar e ligue o teclado '
            'ao ${deviceNoun(context)}.',
            style: t.text.bodyStrong,
          ),
          const ZGap(ZSpace.s),
          _keyboardStatus(),
        ],
      ),
    );
  }

  /// O teclado no cartão de começo: "Teclado conectado ✓", ou o botão para
  /// conectar um.
  Widget _keyboardStatus() {
    final t = context.zt;
    return Wrap(
      spacing: t.space.s,
      runSpacing: t.space.s,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        BlocBuilder<MidiDeviceManager, MidiDeviceState>(
          bloc: _midi,
          builder: (context, midiState) => midiState.connected != null
              ? Text(
                  'Teclado conectado ✓',
                  style: t.text.label.copyWith(color: t.colors.good),
                )
              : OutlinedButton(
                  onPressed: () =>
                      unawaited(showMidiDevicePicker(context, _midi)),
                  child: const Text('Conectar teclado'),
                ),
        ),
      ],
    );
  }

  /// As pastilhas de ordenação. [wrapped] (duas colunas, celular deitado):
  /// as seis à vista, quebrando em linhas, sem rolagem nem esmaecido.
  Widget _sortChips(bool numbered, {bool wrapped = false}) {
    final t = context.zt;
    final keys = [
      for (final k in SortKey.values)
        if (numbered || k != SortKey.number) k,
    ];
    final ordem = _screen.state.ordem;
    _SortChip chipFor(SortKey key) => _SortChip(
      label: '${labelFor(key)}${ordem.arrowFor(key)}',
      selected: ordem.key == key,
      onTap: () => _screen.mudarOrdem(key),
    );
    return Column(
      key: _tourKeys.sort,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ORDENAR POR',
          style: t.text.captionSmall.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.75,
          ),
        ),
        const ZGap(ZSpace.s),
        if (wrapped)
          Wrap(
            spacing: t.space.xs,
            runSpacing: t.space.xs,
            children: [for (final key in keys) chipFor(key)],
          )
        else
          _sortScroller(keys, chipFor),
      ],
    );
  }

  /// As pastilhas de ordenação numa faixa que rola na horizontal. Enquanto
  /// houver pastilhas fora da tela, a borda direita fica esmaecida: "Recentes"
  /// e "Pontuação" têm pista.
  Widget _sortScroller(
    List<SortKey> keys,
    _SortChip Function(SortKey) chipFor,
  ) {
    final mais = _screen.state.pastilhasAlem;
    // Altura fixa da faixa de pastilhas (36): sem degrau na escala para ela.
    return SizedBox(
      height: 36,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) {
          _updateMoreChips(n.metrics);
          return false;
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            _updateMoreChips(n.metrics);
            return false;
          },
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            // A máscara do esmaecido: preto e transparente do próprio
            // ShaderMask, não cores do desenho.
            shaderCallback: (rect) => LinearGradient(
              colors: [
                Colors.black,
                Colors.black,
                mais ? Colors.transparent : Colors.black,
              ],
              stops: const [0, 0.88, 1],
            ).createShader(rect),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: keys.length,
              separatorBuilder: (_, _) => const ZGap.horizontal(ZSpace.s),
              itemBuilder: (context, i) => chipFor(keys[i]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(PieceCatalog catalog) {
    final pieces = filterPieces(
      sortedPieces(
        _effectivePieces(catalog),
        _screen.state.ordem,
        _progress.state,
        progressOf: _progressOf,
      ),
      _screen.state.busca,
    );
    if (pieces.isEmpty) return _emptyList(catalog);
    final now = widget.clock.now();
    return ListView.builder(
      // Girar o aparelho muda a lista de lugar na árvore (uma coluna ou o
      // corpo inteiro): com a chave, ela vai junto e mantém a rolagem.
      key: _listKey,
      controller: _listScroll,
      // 600 linhas iguais: altura fixa deixa a rolagem e a barra exatas.
      itemExtent: 64,
      itemCount: pieces.length,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      itemBuilder: (context, i) {
        final piece = pieces[i];
        final row = _PieceRow(
          piece: piece,
          progress: _progressOf(piece),
          trail: _trailOf(piece),
          tone: _toneInUse(piece),
          now: now,
          match: pieceMatch(piece, _screen.state.busca),
          numbered: catalog.numbered,
          onTap: () => unawaited(_open(piece)),
          onEdit: () => unawaited(_editPiece(piece)),
        );
        // A primeira linha é o alvo do tutorial.
        return i == 0 ? KeyedSubtree(key: _tourKeys.firstRow, child: row) : row;
      },
    );
  }

  /// A lista sem nenhum hino: "Nenhum hino encontrado", com o botão de limpar a
  /// busca quando há uma.
  Widget _emptyList(PieceCatalog catalog) {
    final t = context.zt;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _screen.state.busca.trim().isEmpty
                ? '${catalog.term.nenhumCapitalized} '
                      '${catalog.term.singular} ${catalog.term.encontrado}'
                : '${catalog.term.nenhumCapitalized} '
                      '${catalog.term.singular} com “${_screen.state.busca.trim()}”.',
            textAlign: TextAlign.center,
            style: t.text.caption,
          ),
          if (_screen.state.busca.isNotEmpty)
            TextButton(
              onPressed: _clearSearch,
              child: const Text('Limpar a busca'),
            ),
        ],
      ),
    );
  }
}

class _PieceRow extends StatelessWidget {
  const _PieceRow({
    required this.piece,
    required this.progress,
    required this.trail,
    required this.now,
    required this.onTap,
    this.onEdit,
    this.tone,
    this.numbered = true,
    this.match,
  });

  /// A biblioteca é numerada: a coluna do número existe. Sem ela (B07) o
  /// subtítulo mostra compositor e número de catálogo.
  final bool numbered;

  /// Onde a busca casou neste hino (U14); `null` sem busca.
  final PieceMatch? match;

  final Piece piece;
  final PieceProgress? progress;

  /// Progresso da trilha (resumo pronto do JSON, sem plano — J09). Sem nada
  /// iniciado (`total == 0`), a linha fica como hoje.
  final TrailProgress trail;
  final DateTime now;
  final VoidCallback onTap;

  /// Abre o diálogo de corrigir os dados da música; `null` sem edição.
  final VoidCallback? onEdit;

  /// A transposição em uso (fase Q): a armadura aparece como "3♭ → 0".
  final Transposition? tone;

  /// A armadura da linha: "2 sustenidos", ou "3♭ → 0" com a música
  /// transposta. Vazio sem armadura no catálogo.
  String? get _keyText => switch (piece.fifths) {
    final f? when tone != null => keySignatureTransposed(f, tone),
    final f? => keySignatureLabel(f),
    null => null,
  };

  /// O começo da segunda linha: a armadura ("2 sustenidos"). A autoria só
  /// aparece quando a busca casou nela (letrista, compositor ou título
  /// original), para mostrar por que o hino entrou no resultado.
  TextSpan _lead(BuildContext context) {
    final t = context.zt;
    final style = t.text.caption;
    final highlight = t.colors.accentDark;
    final m = match;
    if (m != null && m.title.isEmpty) {
      final lyricist = piece.lyricist;
      if (m.composer.isNotEmpty) {
        return _highlighted(piece.composer, m.composer, style, highlight);
      }
      if (lyricist != null && m.lyricist.isNotEmpty) {
        return TextSpan(
          style: style,
          children: [
            const TextSpan(text: 'letra: '),
            _highlighted(lyricist, m.lyricist, style, highlight),
          ],
        );
      }
      final original = piece.originalTitle;
      if (original != null && m.originalTitle.isNotEmpty) {
        return TextSpan(
          style: style,
          children: [
            const TextSpan(text: 'original: '),
            _highlighted(original, m.originalTitle, style, highlight),
          ],
        );
      }
    }
    if (!numbered) {
      // Sem número, a linha diz quem compôs e o catálogo (Op. 100 nº 2).
      return TextSpan(
        text: [
          piece.composer,
          if (piece.originalTitle case final o? when o.isNotEmpty) o,
        ].join(' · '),
        style: style,
      );
    }
    return TextSpan(text: _keyText ?? '', style: style);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.zt;
    final score = progress?.bestScore;
    final started = trail.total > 0;
    final edit = onEdit;
    // O que vem depois da armadura (ou da autoria que casou na busca), sem
    // reticências: é o começo quem cede.
    final lead = _lead(context);
    final parts = [
      // A armadura, que nas numeradas abre a linha.
      if (!numbered) ?_keyText,
      if (progress?.lastOpened case final at?) whenStudied(at, now),
      if (score != null) 'melhor $score%',
    ];
    final rest = lead.toPlainText().isEmpty
        ? parts.join(' · ')
        : parts.map((part) => ' · $part').join();
    return InkWell(
      onTap: onTap,
      onLongPress: onEdit,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: t.colors.borderSoft)),
        ),
        child: Row(
          children: [
            // Sem numeração (clássicos), a coluna do número não existe.
            if (numbered) ...[
              _numberCell(context),
              const ZGap.horizontal(ZSpace.xs),
            ] else
              const ZGap.horizontal(ZSpace.xxs),
            Expanded(child: _titleColumn(context, lead, rest)),
            const ZGap.horizontal(ZSpace.m),
            if (edit != null) _editButton(context, edit),
            // Só quem começou a trilha tem progresso à direita; sem ela, a
            // coluna fica vazia (nada de "—" em 600 linhas).
            if (started) _TrailCell(trail: trail),
          ],
        ),
      ),
    );
  }

  /// O número do hinário, na coluna da esquerda: é por ele que se acha um
  /// hino. Algarismos de largura fixa para alinhar. Sem número, um ícone; a
  /// importada mostra uma pauta no lugar do número.
  Widget _numberCell(BuildContext context) {
    final t = context.zt;
    final imported = piece.libraryId == kImportedLibraryId;
    // Largura fixa da coluna do número (38): sem degrau na escala para ela.
    return SizedBox(
      width: 38,
      child: piece.number == null
          ? Icon(
              imported ? Icons.audio_file_outlined : Icons.remove,
              size: 18,
              color: t.colors.inkCaption,
              semanticLabel: imported ? 'importada' : null,
            )
          : Text(
              '${piece.number}',
              style: t.text.bodyStrong.copyWith(
                color: t.colors.inkCaption,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
    );
  }

  /// O título (com o que a busca casou em destaque) e a linha de baixo.
  Widget _titleColumn(BuildContext context, TextSpan lead, String rest) {
    final t = context.zt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text.rich(
          _highlighted(
            piece.title,
            match?.title ?? const [],
            t.text.bodyStrong,
            t.colors.accentDark,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const ZGap(ZSpace.xxs),
        _SubtitleLine(lead: lead, rest: rest),
      ],
    );
  }

  /// Corrigir os dados da música (nome, compositor…), em qualquer biblioteca;
  /// apagar a importada fica no diálogo.
  Widget _editButton(BuildContext context, VoidCallback edit) => IconButton(
    tooltip: 'Editar dados da música',
    onPressed: edit,
    iconSize: 20,
    color: context.zt.colors.iconQuiet,
    style: IconButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size(36, 36),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: const Icon(Icons.edit_outlined),
  );
}

/// [text] com os trechos [ranges] em negrito e na cor de destaque.
TextSpan _highlighted(
  String text,
  List<TextSpanRange> ranges,
  TextStyle style,
  Color highlightColor,
) {
  if (ranges.isEmpty) return TextSpan(text: text, style: style);
  final bold = style.copyWith(
    fontWeight: FontWeight.w800,
    color: highlightColor,
  );
  final spans = <TextSpan>[];
  var at = 0;
  for (final r in ranges) {
    final start = r.start.clamp(0, text.length);
    final end = r.end.clamp(start, text.length);
    if (start > at) spans.add(TextSpan(text: text.substring(at, start)));
    if (end > start) {
      spans.add(TextSpan(text: text.substring(start, end), style: bold));
    }
    at = end;
  }
  if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
  return TextSpan(style: style, children: spans);
}

/// Segunda linha da lista: o começo (armadura, ou a autoria que casou na
/// busca) cede (reticências) para que "nível", "quando" e "melhor" apareçam
/// inteiros.
class _SubtitleLine extends StatelessWidget {
  const _SubtitleLine({required this.lead, required this.rest});

  /// A armadura (ou o campo que casou na busca), já com os negritos.
  final TextSpan lead;
  final String rest;

  @override
  Widget build(BuildContext context) {
    final style = context.zt.text.caption;
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: rest, style: style),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();
        final leadMax = (box.maxWidth - painter.width).clamp(0.0, box.maxWidth);
        painter.dispose();
        return Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: leadMax),
              child: Text.rich(
                lead,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (rest.isNotEmpty)
              Flexible(
                child: Text(
                  rest,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A coluna da direita da linha: a barra do progresso da trilha e, embaixo,
/// "13/75" (e as puladas). Concluída: a barra cheia e o ✓.
class _TrailCell extends StatelessWidget {
  const _TrailCell({required this.trail});

  final TrailProgress trail;

  @override
  Widget build(BuildContext context) {
    final t = context.zt;
    final concluded = trail.finalApproved;
    // Largura fixa da coluna de progresso (84): sem degrau na escala para ela.
    return SizedBox(
      width: 84,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TrailProgressBar(
                done: concluded ? trail.total : trail.done,
                skipped: concluded ? 0 : trail.skipped,
                total: trail.total,
                width: 48,
              ),
              if (concluded)
                Padding(
                  padding: EdgeInsets.only(left: t.space.xs),
                  child: Tooltip(
                    message: 'Trilha concluída',
                    child: Icon(
                      Icons.check_circle,
                      size: 16,
                      color: t.colors.good,
                    ),
                  ),
                ),
            ],
          ),
          const ZGap(ZSpace.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '${trail.done}/${trail.total}'
              '${trail.skipped > 0 ? ' · ${trail.skipped} pul.' : ''}',
              maxLines: 1,
              style: t.text.captionSmall.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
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
    final t = context.zt;
    return Material(
      color: selected ? t.colors.ink : t.colors.surface,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? t.colors.ink : t.colors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        // Altura fixa da pastilha (36): sem degrau na escala para ela.
        child: Container(
          height: 36,
          padding: EdgeInsets.symmetric(horizontal: t.space.m),
          // Do tamanho do texto: num `Wrap` (celular deitado) um `alignment`
          // no Container esticaria cada pastilha à largura da coluna.
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: selected
                  ? t.text.label.copyWith(color: t.colors.onAccent)
                  : t.text.caption.copyWith(color: t.colors.ink),
            ),
          ),
        ),
      ),
    );
  }
}
