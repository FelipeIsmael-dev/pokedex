# Pokédex Personalizada — Monorepo (Flutter + Backend BFF)

Aplicativo mobile em **Flutter** integrado a um **backend próprio em Node.js/Express** que funciona no padrão
**BFF (Backend for Frontend)**: o backend consome a **PokéAPI** pública, enriquece os dados com as informações
customizadas do usuário (apelido, nível e anotações) gravadas em **SQLite** e expõe os endpoints REST consumidos
pelo aplicativo.

O app **nunca** fala com a PokéAPI diretamente — toda comunicação passa pelo backend.

---

## 1. API Externa Consumida

| Item | Valor |
| :--- | :--- |
| **Nome** | PokéAPI |
| **Endereço base** | `https://pokeapi.co/api/v2/` |
| **Endpoint usado** | `GET /pokemon/{nameOrId}` |
| **Tipo** | REST / JSON (somente leitura) |
| **Autenticação** | Não requer chave de API |

O backend reduz o payload gigante da PokéAPI para apenas os campos usados pelo app
(sprites, tipos, habilidades, altura, peso e status base).

---

## 2. Estrutura do Monorepo

```text
pokedex/
├── backend/                     # API REST (Node.js + Express + SQLite)
│   ├── src/
│   │   ├── db/index.js          # Conexão SQLite e criação da tabela
│   │   ├── routes/
│   │   │   ├── pokemons.js      # Busca na PokéAPI
│   │   │   └── myPokemons.js    # CRUD da coleção + comparação
│   │   ├── services/pokeapi.js  # Cliente HTTP da PokéAPI
│   │   └── server.js            # Express, CORS e tratamento de erros
│   ├── .env
│   └── package.json
├── frontend/                    # Aplicativo Mobile em Flutter
│   ├── lib/
│   │   ├── config.dart          # URL base do backend
│   │   ├── models/              # DTOs com fromJson / toJson
│   │   ├── services/api_service.dart
│   │   ├── screens/             # As 4 telas do app
│   │   ├── widgets/             # Componentes reutilizáveis
│   │   └── main.dart
│   ├── test/                    # Testes dos modelos e do ApiService
│   └── pubspec.yaml
└── README.md
```

---

## 3. Pré-requisitos

| Ferramenta | Versão testada | Observação |
| :--- | :--- | :--- |
| Node.js | **26.0.0** (mínimo **22.5**) | O backend usa o módulo nativo `node:sqlite`, sem dependências compiladas |
| npm | 11.x | |
| Flutter SDK | **3.47.1** (Dart 3.13) | |

---

## 4. Como executar o Backend

```bash
cd backend
npm install
cp .env.example .env
npm start
```

O servidor sobe em `http://localhost:3000`. O banco SQLite é criado automaticamente em
`backend/data/pokedex.sqlite` na primeira execução.

O arquivo `.env` não é versionado; copie `.env.example` e ajuste se precisar. Todos os
valores possuem padrão no código, então o backend também sobe sem o `.env`:

```env
PORT=3000
POKEAPI_BASE_URL=https://pokeapi.co/api/v2
DB_PATH=./data/pokedex.sqlite
```

Durante o desenvolvimento, `npm run dev` reinicia o servidor a cada alteração.

### CORS

O middleware está configurado com `Access-Control-Allow-Origin: *`, liberando requisições de qualquer
origem para permitir testes no Flutter Web e em navegadores sem bloqueio de rede.

---

## 5. Endpoints da API Própria

| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `GET` | `/api/pokemons/search/:nameOrId` | Consulta a PokéAPI, extrai os dados essenciais (sprites, tipos, status base) e retorna ao frontend |
| `GET` | `/api/my-pokemons` | Retorna todos os Pokémons gravados na coleção do usuário |
| `GET` | `/api/my-pokemons/:id` | Retorna um Pokémon específico da coleção |
| `POST` | `/api/my-pokemons` | Adiciona um novo Pokémon à coleção com apelido, nível e anotações |
| `PUT` | `/api/my-pokemons/:id` | Atualiza os dados customizados (apelido, nível, anotações) |
| `DELETE` | `/api/my-pokemons/:id` | Remove um Pokémon da coleção |
| `GET` | `/api/my-pokemons/compare?ids=1,2` | Retorna o comparativo estruturado entre dois ou mais Pokémons salvos |

### Exemplos

**Buscar na PokéAPI**

```bash
curl http://localhost:3000/api/pokemons/search/pikachu
```

```json
{
  "pokemonId": 25,
  "name": "pikachu",
  "height": 4,
  "weight": 60,
  "baseExperience": 112,
  "types": ["electric"],
  "abilities": ["static", "lightning-rod"],
  "spriteUrl": "https://raw.githubusercontent.com/PokeAPI/sprites/.../25.png",
  "artworkUrl": "https://raw.githubusercontent.com/PokeAPI/sprites/.../25.png",
  "stats": {
    "hp": 35, "attack": 55, "defense": 40,
    "specialAttack": 50, "specialDefense": 50, "speed": 90
  }
}
```

**Capturar (salvar na coleção)**

```bash
curl -X POST http://localhost:3000/api/my-pokemons \
  -H "Content-Type: application/json" \
  -d '{"nameOrId":"pikachu","nickname":"Faisca","level":50,"notes":"Rapido e versatil"}'
```

**Atualizar os dados customizados**

```bash
curl -X PUT http://localhost:3000/api/my-pokemons/1 \
  -H "Content-Type: application/json" \
  -d '{"nickname":"Faisca II","level":55,"notes":"Novo set de batalha"}'
```

**Comparar dois Pokémons salvos**

```bash
curl "http://localhost:3000/api/my-pokemons/compare?ids=1,2"
```

A resposta traz a lista `pokemons`, o array `comparison` (um item por atributo, com o valor de cada
Pokémon e a marcação `isHighest` de quem tem o maior valor) e `levelComparison`.

### Códigos de erro

| Status | Quando acontece |
| :--- | :--- |
| `400` | Apelido vazio, nível fora de 1–100 ou menos de 2 ids na comparação |
| `404` | Pokémon inexistente na PokéAPI ou id ausente na coleção |
| `502` / `503` | Falha de comunicação com a PokéAPI |

---

## 6. Como executar o Frontend (Flutter)

Com o backend **já rodando**:

```bash
cd frontend
flutter pub get
flutter run
```

### Endereço do backend por plataforma

O arquivo `lib/config.dart` escolhe a URL automaticamente:

| Plataforma | URL usada |
| :--- | :--- |
| Flutter Web / iOS Simulator / macOS | `http://localhost:3000` |
| Emulador Android | `http://10.0.2.2:3000` |

Para apontar para outro endereço (dispositivo físico na mesma rede, por exemplo):

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
```

Para rodar no navegador:

```bash
flutter run -d chrome
```

### Permissões de rede já configuradas

- **macOS**: `com.apple.security.network.client` nos arquivos de entitlements.
- **Android**: `android.permission.INTERNET` e `usesCleartextTraffic="true"` (o backend roda em HTTP).
- **iOS**: `NSAllowsLocalNetworking` no `Info.plist`.

### Testes

```bash
cd frontend
flutter test
```

---

## 7. Telas do Aplicativo

1. **Minha Pokédex (Home — Read & Delete)** — `lib/screens/my_pokedex_screen.dart`
   - `GridView` com a coleção salva.
   - Busca por apelido ou nome e filtros rápidos por tipo (apenas os tipos presentes na coleção).
   - Botão de exclusão com `AlertDialog` de confirmação.
   - `Checkbox` em cada card para escolher quem vai para a comparação; com 2 ou mais selecionados
     aparece o botão flutuante **Comparar**.

2. **Buscar e Capturar (Create)** — `lib/screens/search_capture_screen.dart`
   - Campo de busca por nome ou ID oficial.
   - Pré-visualização com artwork, tipos, altura, peso, habilidades e status base.
   - Formulário com Apelido, Nível (`Slider` de 1 a 100) e Anotações estratégicas.
   - Botão **Capturar / Salvar na Coleção**.

3. **Detalhes e Edição (Update)** — `lib/screens/pokemon_detail_screen.dart`
   - Visualização detalhada dos dados e status.
   - Campos editáveis de Apelido, Nível e Anotações.
   - Botão de salvamento que chama o endpoint `PUT`.

4. **Central de Comparação** — `lib/screens/comparison_screen.dart`
   - Comparativo das estatísticas base (HP, Attack, Defense, Sp. Atk, Sp. Def, Speed) e do nível.
   - `LinearProgressIndicator` por Pokémon, com destaque e troféu para o maior atributo.
   - Resumo de quantos atributos cada Pokémon lidera.

---

## 8. Requisitos Técnicos Atendidos no Flutter

- Pacote **`http`** para as chamadas de rede (`lib/services/api_service.dart`).
- Métodos assíncronos com `async` / `await` / `Future` em todas as chamadas.
- Serialização de JSON por classes de modelo (DTOs) com `fromJson` e `toJson`
  (`lib/models/`: `PokemonPreview`, `MyPokemon`, `BaseStats`, `CaptureRequest`, `PokemonComparison`).
- Estados de interface tratados: carregamento com `CircularProgressIndicator`, sucesso, vazio e
  erro com `try` / `catch` convertendo falhas em `ApiException` e exibindo mensagem com opção de
  **Tentar novamente**.

---

## 9. Modelo de Dados (SQLite)

Tabela `my_pokemons`:

| Coluna | Tipo | Observação |
| :--- | :--- | :--- |
| `id` | INTEGER PK | Autoincremento |
| `pokemon_id` | INTEGER | ID oficial na PokéAPI |
| `name` | TEXT | Nome oficial |
| `nickname` | TEXT | **Customizado pelo usuário** |
| `level` | INTEGER | **Customizado**, com `CHECK` entre 1 e 100 |
| `notes` | TEXT | **Customizado** — anotações de batalha |
| `sprite_url`, `artwork_url` | TEXT | Imagens vindas da PokéAPI |
| `types` | TEXT | JSON com os tipos |
| `stats` | TEXT | JSON com os status base |
| `height`, `weight` | INTEGER | Dados da PokéAPI |
| `created_at`, `updated_at` | TEXT | Datas de criação e atualização |

Os dados da PokéAPI são gravados junto com o registro para que a listagem não precise consultar a
API externa a cada abertura do app.

---

## 10. Relatório e Capturas de Tela

- **`docs/relatorio-pokedex.pdf`** — relatório em PDF com as capturas de tela da aplicação em execução
  (listagem, busca e captura, edição, diálogo de exclusão e comparação).
- **`docs/screenshots/`** — as mesmas imagens em JPG, numeradas na ordem do relatório.

---

## 11. Checklist de Entregáveis

| Item | Onde está |
| :--- | :--- |
| Código-fonte em monorepo | `backend/` e `frontend/` neste repositório |
| README com instruções de instalação e execução | este arquivo (seções 4 e 6) |
| Identificação da API externa (PokéAPI) | seção 1 deste README |
| Relatório PDF com capturas de tela | `docs/relatorio-pokedex.pdf` |
