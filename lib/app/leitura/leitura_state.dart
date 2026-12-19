import 'package:zywny_bloc/zywny_bloc.dart';
import 'package:zywny_comum/leitura/music_reading/music_summary.dart'
    show MusicSummary;

/// O que a tela da "Leitura pela música" mostra: a medida em curso, a música medida,
/// ou o motivo de ela não servir.
class LeituraState extends Equatable {
  const LeituraState({this.summary, this.recusa});

  /// A música medida, quando ela serve para a trilha.
  final MusicSummary? summary;

  /// Por que a música não entra na trilha.
  final String? recusa;

  /// Ainda medindo.
  bool get medindo => summary == null && recusa == null;

  LeituraState copyWith({MusicSummary? summary, String? recusa}) =>
      LeituraState(
        summary: summary ?? this.summary,
        recusa: recusa ?? this.recusa,
      );

  @override
  List<Object?> get props => [summary, recusa];
}
