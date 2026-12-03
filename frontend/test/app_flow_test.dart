import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_app/main.dart';

import 'fake_backend.dart';

Future<FakeBackend> pumpApp(WidgetTester tester, {bool seed = true}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);

  final backend = FakeBackend(seed: seed);
  await tester.pumpWidget(PokedexApp(controller: backend.controller()));
  await tester.pumpAndSettle();
  return backend;
}

Future<void> scrollTo(WidgetTester tester, Finder target) async {
  final scrollable = find.byWidgetPredicate(
    (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
  ).hitTestable().first;
  await tester.scrollUntilVisible(target, 300, scrollable: scrollable);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lista a coleção com favoritos e alterna a estrela', (tester) async {
    final backend = await pumpApp(tester);

    expect(find.text('Minha Pokédex'), findsOneWidget);
    expect(find.text('2 Pokémon salvos'), findsOneWidget);
    expect(find.text('Charizard'), findsOneWidget);
    expect(find.text('"Hydro"'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);

    await tester.tap(find.byTooltip('Favoritar'));
    await tester.pumpAndSettle();

    expect(backend.calls, contains('PATCH /api/my-pokemons/2'));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
  });

  testWidgets('filtra por tipo e busca por apelido', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Água'));
    await tester.pumpAndSettle();
    expect(find.text('Charizard'), findsNothing);
    expect(find.text('Blastoise'), findsOneWidget);

    await tester.tap(find.text('Todos'));
    await tester.enterText(find.byType(TextField), 'ign');
    await tester.pumpAndSettle();
    expect(find.text('Charizard'), findsOneWidget);
    expect(find.text('Blastoise'), findsNothing);
  });

  testWidgets('seleciona dois Pokémon e abre a comparação', (tester) async {
    await pumpApp(tester);

    final dots = find.bySemanticsLabel('Selecionar para comparação');
    await tester.tap(dots.at(0));
    await tester.pumpAndSettle();
    expect(find.text('Selecione +1'), findsOneWidget);

    await tester.tap(dots.at(1));
    await tester.pumpAndSettle();
    expect(find.text('2 Pokémon selecionados'), findsOneWidget);

    await tester.tap(find.text('Comparar').last);
    await tester.pumpAndSettle();

    expect(find.text('Central de Comparação'), findsOneWidget);
    expect(find.text('VS'), findsOneWidget);
    expect(find.textContaining('tem Vantagem Elemental'), findsOneWidget);
    expect(find.text('Slot A Favorecido'), findsOneWidget);

    await scrollTo(tester, find.text('Destaques Táticos'));
    expect(find.text('Destaques Táticos'), findsOneWidget);
  });

  testWidgets('abre os detalhes, salva e solta o Pokémon', (tester) async {
    final backend = await pumpApp(tester);

    await tester.tap(find.text('Charizard'));
    await tester.pumpAndSettle();
    expect(find.text('Detalhes do Pokémon'), findsOneWidget);
    expect(find.text('Galeria de Sprites'), findsOneWidget);

    await scrollTo(tester, find.text('Nível Atual do Pokémon'));
    await tester.enterText(find.byType(TextFormField).first, 'Ignis II');
    await scrollTo(tester, find.text('Salvar Alterações'));
    await tester.tap(find.text('Salvar Alterações'));
    await tester.pumpAndSettle();
    expect(backend.calls, contains('PUT /api/my-pokemons/1'));
    expect(backend.collection.firstWhere((p) => p['id'] == 1)['nickname'], 'Ignis II');

    await tester.tap(find.text('Soltar'));
    await tester.pumpAndSettle();
    expect(find.text('Soltar Pokémon?'), findsOneWidget);

    await tester.tap(find.text('Sim, Soltar Pokémon'));
    await tester.pumpAndSettle();
    expect(backend.calls, contains('DELETE /api/my-pokemons/1'));
    expect(find.text('1 Pokémon salvo'), findsOneWidget);
  });

  testWidgets('busca e captura usando o nome oficial quando o apelido está vazio', (tester) async {
    final backend = await pumpApp(tester, seed: false);

    expect(find.text('Sua Pokédex está vazia'), findsOneWidget);
    await tester.tap(find.text('Capturar Pokémon'));
    await tester.pumpAndSettle();
    expect(find.text('Importar Pokémon'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '445');
    await tester.tap(find.widgetWithText(FilledButton, 'Buscar'));
    await tester.pumpAndSettle();

    expect(find.text('Garchomp'), findsWidgets);
    expect(find.text('GEN IV • SINNOH'), findsOneWidget);
    expect(find.text('Total 600 BST'), findsOneWidget);

    await scrollTo(tester, find.text('Capturar / Adicionar à Pokédex'));
    await tester.tap(find.text('Capturar / Adicionar à Pokédex'));
    await tester.pumpAndSettle();

    expect(backend.collection.single['nickname'], 'Garchomp');
    expect(find.text('Detalhes do Pokémon'), findsOneWidget);
  });
}
