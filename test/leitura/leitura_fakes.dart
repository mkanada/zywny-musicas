// O que a tela da "Leitura pela música" precisa num teste sem o Verovio nem o teclado.

import 'package:flutter_midi_command_platform_interface/flutter_midi_command_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zywny/app/leitura/leitura_cubit.dart';
import 'package:zywny_clock/zywny_clock.dart';
import 'package:zywny_comum/leitura/course/deps_de_exercicio.dart';
import 'package:zywny_comum/leitura/music_reading/music_reading.dart';
import 'package:zywny_comum/leitura/music_track/music_catalog.dart';
import 'package:zywny_comum/leitura/music_track/music_item.dart';
import 'package:zywny_comum/settings/settings_cubit.dart';
import 'package:zywny_midi/midi_device_manager.dart';

class _SemAparelhos extends MidiCommandPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<List<MidiDevice>?> get devices async => const <MidiDevice>[];

  @override
  Stream<MidiPacket>? get onMidiDataReceived => null;

  @override
  Stream<MidiSetupChange>? get onMidiSetupChanged => null;
}

/// O `setUp` dos testes: sem teclado e com as preferências em memória.
void instalarPlataformasFalsas() {
  MidiCommandPlatform.instance = _SemAparelhos();
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// Um catálogo que já sabe a resposta da medida, sem o Verovio.
class CatalogoFalso implements MusicCatalog {
  CatalogoFalso(this._medir);

  final Future<List<MusicSummary>> Function() _medir;

  @override
  Future<List<MusicSummary>> refresh({
    void Function(int done, int total)? onProgress,
  }) => _medir();

  @override
  Future<MusicSongPlan?> planOf(
    String hash, {
    MusicItemLayer layer = MusicItemLayer.melody,
  }) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// O resumo de um hino; com [recusas], ele não serve para a trilha.
MusicSummary resumo({List<MusicRejectionInfo> recusas = const []}) =>
    MusicSummary(
      hash: 'h1',
      name: 'h1.musicxml',
      title: 'Santo, Santo!',
      version: kMusicMeterVersion,
      transpose: '0',
      tonicPc: 0,
      minor: false,
      meters: const ['4/4'],
      measures: 16,
      rejections: recusas,
      sectionLevels: const [kMusicFreeLevel],
      servedLevels: const [kMusicFreeLevel],
      lacks: const {},
      lines: const [],
    );

/// O Cubit da tela sobre [medir], com as dependências descartadas no fim do teste.
LeituraCubit cubitFalso(Future<List<MusicSummary>> Function() medir) {
  final settings = SettingsCubit();
  final midi = MidiDeviceManager();
  addTearDown(() async {
    await settings.close();
    await midi.close();
  });
  return LeituraCubit(
    catalog: CatalogoFalso(medir),
    exercicio: DepsDeExercicio(
      clock: SystemClock(),
      settings: settings,
      midi: midi,
      usoNoCurso: false,
    ),
  );
}
