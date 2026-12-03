// DS01: o app monta o tema dos tokens, igual ao de antes.
import 'package:flutter_test/flutter_test.dart';
import 'package:zywny_comum/ui/theme.dart';
import 'package:zywny_ui/zywny_ui.dart';

void main() {
  test('o tema dos tokens é o mesmo do buildAppTheme() de antes', () {
    final novo = buildAppTheme(ZywnyTokens.classic);
    expect(novo.colorScheme, kAppColorScheme);
    expect(
      novo.scaffoldBackgroundColor,
      buildAppTheme().scaffoldBackgroundColor,
    );
    expect(novo.extension<ZywnyTokens>(), same(ZywnyTokens.classic));
  });
}
