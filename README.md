# Pokédex Personalizada — Monorepo (Flutter + Backend BFF)

Aplicativo mobile em **Flutter** integrado a uma **API REST própria em Node.js/Express** no padrão
**BFF (Backend for Frontend)**: o backend consome a **PokéAPI** pública, enriquece os dados com as informações
customizadas do usuário (apelido, nível e anotações) gravadas em **PostgreSQL** e expõe os endpoints REST
consumidos pelo aplicativo.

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

O backend valida o payload recebido da PokéAPI e o reduz apenas aos campos usados pelo app
(sprites, tipos, habilidades, altura, peso e status base).

---

## 2. Estrutura do Monorepo

```text
pokedex/
├── backend/
│   ├── src/
│   │   ├── config/env.js                 # Leitura e validação das variáveis de ambiente
│   │   ├── database/
│   │   │   ├── migrations/               # Migrações SQL versionadas
│   │   │   ├── scripts/setup.js          # Cria papéis, banco, schema e privilégios
│   │   │   ├── scripts/migrate.js        # Aplica as migrações pendentes
│   │   │   ├── migrator.js
│   │   │   ├── pool.js
│   │   │   └── transaction.js
│   │   ├── modules/
│   │   │   ├── pokemon/                  # Busca na PokéAPI (client, service, controller, rotas, schemas)
│   │   │   ├── collection/               # Coleção do usuário (repository, service, controller, rotas, schemas)
│   │   │   └── health/                   # Health check
│   │   ├── shared/                       # Erros, validação comum, logger e middlewares
│   │   ├── app.js                        # Montagem do Express e middlewares de segurança
│   │   ├── container.js                  # Injeção de dependências
│   │   └── server.js                     # Inicialização e desligamento gracioso
│   ├── test/                             # Testes (node:test + supertest)
│   ├── docker-compose.yml                # PostgreSQL opcional via Docker
│   ├── .env.example
│   └── package.json
├── frontend/                             # Aplicativo Flutter
│   ├── lib/
│   │   ├── config.dart                   # URL base do backend
│   │   ├── models/                       # DTOs com fromJson / toJson
│   │   ├── services/api_service.dart     # Cliente HTTP do backend
│   │   ├── state/pokedex_controller.dart # Estado compartilhado entre as abas (ChangeNotifier)
│   │   ├── theme/                        # Design system: cores, tema, tipos e atributos
│   │   ├── utils/                        # Formatação, geração/região e análise de matchup
│   │   ├── widgets/                      # Componentes reutilizáveis
│   │   ├── screens/                      # As 4 abas do app
│   │   └── main.dart
│   ├── test/                             # Testes de modelos, lógica e fluxos de tela
│   └── pubspec.yaml
└── README.md
```

Cada módulo do backend segue as mesmas camadas:

| Camada | Responsabilidade |
| :--- | :--- |
| `*.routes.js` | Declara as rotas e aplica a validação de `params`, `query` e `body` |
| `*.controller.js` | Traduz HTTP ↔ serviço e valida a resposta antes de enviá-la |
| `*.service.js` | Regras de negócio |
| `*.repository.js` / `*.client.js` | Acesso ao PostgreSQL / à PokéAPI |
| `*.schemas.js` | Schemas Zod de entrada e de saída |

---

## 3. Pré-requisitos

| Ferramenta | Versão | Observação |
| :--- | :--- | :--- |
| Node.js | **24.x** (mínimo **22.9**) | O `.env` é carregado nativamente (`--env-file-if-exists`) |
| PostgreSQL | **18** (mínimo **15**) | Instalação local ou via `docker compose` |
| Flutter SDK | 3.44+ | |

---

## 4. Como executar o Backend

### 4.1 Configuração

```bash
cd backend
npm install
cp .env.example .env
```

Edite o `.env`, troque as senhas de exemplo e preencha `DB_ADMIN_PASSWORD` com a senha do superusuário
do PostgreSQL. As senhas dos papéis da aplicação precisam ter pelo menos 12 caracteres.

| Variável | Padrão | Descrição |
| :--- | :--- | :--- |
| `PORT` / `HOST` | `3000` / `0.0.0.0` | Endereço do servidor |
| `CORS_ORIGINS` | `*` | Origens permitidas, separadas por vírgula. Restrinja em produção |
| `TRUST_PROXY` | `false` | Use `true` atrás de um proxy reverso |
| `RATE_LIMIT_WINDOW_MS` / `RATE_LIMIT_MAX` | `900000` / `300` | Limite de requisições por IP em `/api` |
| `POKEAPI_BASE_URL` / `POKEAPI_TIMEOUT_MS` | PokéAPI / `8000` | Somente HTTPS |
| `DB_HOST` / `DB_PORT` / `DB_NAME` / `DB_SSL` | `localhost` / `5432` / `pokedex` / `false` | Conexão |
| `DB_USER` / `DB_PASSWORD` | — | Papel da aplicação (apenas `SELECT`, `INSERT`, `UPDATE`, `DELETE`) |
| `DB_MIGRATION_USER` / `DB_MIGRATION_PASSWORD` | — | Papel dono do schema, usado só nas migrações |
| `DB_ADMIN_USER` / `DB_ADMIN_PASSWORD` | `postgres` / — | Superusuário, usado só pelo `db:setup` |

Toda a configuração é validada na inicialização; valores inválidos impedem a API de subir, sem expor os
segredos na mensagem de erro.

### 4.2 Banco de dados

Com o PostgreSQL rodando (local ou `docker compose up -d` dentro de `backend/`):

```bash
npm run db:setup     # cria os papéis, o banco, o schema "pokedex" e os privilégios
npm run db:migrate   # cria as tabelas
```

Os dois comandos são idempotentes. Depois do setup, `DB_ADMIN_PASSWORD` pode ser removido do `.env`.

### 4.3 Execução

```bash
npm start            # produção
npm run dev          # reinicia a cada alteração
npm test             # testes
```

O servidor sobe em `http://localhost:3000` e recusa iniciar se as migrações não tiverem sido aplicadas.

---

## 5. Endpoints da API

| Método | Rota | Descrição | Sucesso |
| :--- | :--- | :--- | :--- |
| `GET` | `/health` | Estado da API e do banco | `200` / `503` |
| `GET` | `/api/pokemons/search/:nameOrId` | Consulta a PokéAPI e retorna os dados essenciais | `200` |
| `GET` | `/api/my-pokemons?limit=&offset=` | Lista a coleção (mais recentes primeiro, `limit` até 200) | `200` |
| `GET` | `/api/my-pokemons/:id` | Retorna um Pokémon da coleção | `200` |
| `POST` | `/api/my-pokemons` | Captura um Pokémon com apelido, nível e anotações | `201` |
| `PUT` | `/api/my-pokemons/:id` | Substitui apelido, nível, anotações e favorito | `200` |
| `PATCH` | `/api/my-pokemons/:id` | Atualiza apenas os campos enviados (ex.: `{"isFavorite": true}`) | `200` |
| `DELETE` | `/api/my-pokemons/:id` | Remove um Pokémon da coleção | `204` |
| `GET` | `/api/my-pokemons/compare?ids=1,2` | Compara de 2 a 6 Pokémons salvos | `200` |

### Regras de validação

| Campo | Regra |
| :--- | :--- |
| `nameOrId` | Letras, números e hífens, até 50 caracteres; IDs numéricos entre 1 e 100000 |
| `pokemonId` | Inteiro entre 1 e 100000 (informe `pokemonId` **ou** `nameOrId`) |
| `nickname` | Obrigatório, 1–30 caracteres após `trim`, sem caracteres de controle |
| `level` | Inteiro (número JSON) entre 1 e 100 |
| `notes` | Opcional, até 500 caracteres, sem caracteres de controle (quebras de linha permitidas) |
| `isFavorite` | Booleano JSON; padrão `false` no `POST` e no `PUT` |
| corpo do `PATCH` | Ao menos um entre `nickname`, `level`, `notes` e `isFavorite` |
| `:id` | Inteiro positivo de 32 bits |
| `ids` | De 2 a 6 ids distintos separados por vírgula |

Campos desconhecidos no corpo ou na query são rejeitados. Toda resposta também é validada contra um schema
antes de ser enviada; se não corresponder, a API responde `500` sem vazar dados.

### Exemplos

```bash
curl http://localhost:3000/api/pokemons/search/pikachu

curl -X POST http://localhost:3000/api/my-pokemons \
  -H "Content-Type: application/json" \
  -d '{"nameOrId":"pikachu","nickname":"Faisca","level":50,"notes":"Rapido e versatil"}'

curl -X PUT http://localhost:3000/api/my-pokemons/1 \
  -H "Content-Type: application/json" \
  -d '{"nickname":"Faisca II","level":55,"notes":"Novo set de batalha"}'

curl "http://localhost:3000/api/my-pokemons/compare?ids=1,2"
```

### Formato de erro

```json
{
  "error": "O nível deve ser um número inteiro entre 1 e 100.",
  "code": "VALIDATION_ERROR",
  "details": [{ "field": "body.level", "message": "O nível deve ser um número inteiro entre 1 e 100." }]
}
```

| Status | `code` | Quando acontece |
| :--- | :--- | :--- |
| `400` | `VALIDATION_ERROR` / `INVALID_JSON` | Entrada inválida ou JSON malformado |
| `404` | `NOT_FOUND` | Pokémon inexistente na PokéAPI, id ausente na coleção ou rota inexistente |
| `413` | `PAYLOAD_TOO_LARGE` | Corpo acima de 10 KB |
| `415` | `UNSUPPORTED_MEDIA_TYPE` | `POST`/`PUT`/`PATCH` sem `Content-Type: application/json` |
| `429` | `RATE_LIMITED` | Limite de requisições excedido |
| `502` / `503` / `504` | `BAD_GATEWAY` / `SERVICE_UNAVAILABLE` / `GATEWAY_TIMEOUT` | Falha na PokéAPI ou no banco |

---

## 6. Segurança

- **SQL**: todas as consultas usam parâmetros (`$1`, `$2`…); nenhum valor do usuário é concatenado em SQL.
- **Menor privilégio**: a API conecta com um papel que só faz DML no schema `pokedex`; DDL fica com o papel
  de migração e o superusuário só é usado no setup. `PUBLIC` não tem acesso ao banco nem ao schema.
- **Validação**: Zod em `params`, `query`, `body`, nas respostas, nas variáveis de ambiente e no payload da
  PokéAPI; o banco repete as regras com `CHECK`, `NOT NULL`, `UNIQUE` e chaves estrangeiras.
- **HTTP**: Helmet, CORS configurável, rate limit, limite de 10 KB no corpo, `Cache-Control: no-store`,
  timeouts de requisição e mensagens de erro genéricas para falhas internas.
- **PokéAPI**: apenas HTTPS, sem seguir redirecionamentos, com timeout e limite de 5 MB na resposta; URLs de
  imagem que não sejam HTTPS são rejeitadas.
- **Banco**: `statement_timeout`, `idle_in_transaction_session_timeout`, suporte a TLS (`DB_SSL=true`) e
  Docker publicando a porta apenas em `127.0.0.1`.

---

## 7. Modelo de Dados (PostgreSQL)

Schema `pokedex`, normalizado:

| Tabela | Conteúdo | Destaques |
| :--- | :--- | :--- |
| `pokemon_species` | Cache dos dados da PokéAPI (nome, medidas, sprites, status base) | PK = ID oficial, nome `UNIQUE`, `CHECK` em status (0–255) e URLs HTTPS |
| `pokemon_types` | Tipos (`fire`, `water`…) | Identidade, nome `UNIQUE` |
| `pokemon_species_types` | Relação N:N espécie ↔ tipo | PK `(species_id, slot)`, slot 1–2 |
| `captured_pokemons` | Coleção do usuário: apelido, nível, anotações e favorito | FK para a espécie, `CHECK` de nível 1–100, `varchar(30)` / `varchar(500)`, `is_favorite boolean` |
| `schema_migrations` | Controle das migrações aplicadas | Checksum SHA-256; inacessível ao papel da API |

A view `captured_pokemon_details` (`security_invoker`) junta coleção, espécie e tipos. `created_at` e
`updated_at` são `timestamptz`, com `updated_at` mantido por trigger. Há índices para as FKs e para a
ordenação da listagem.

---

## 8. Como executar o Frontend (Flutter)

Com o backend **já rodando**:

```bash
cd frontend
flutter pub get
flutter run
```

| Plataforma | URL usada |
| :--- | :--- |
| Flutter Web / iOS Simulator / macOS | `http://localhost:3000` |
| Emulador Android | `http://10.0.2.2:3000` |

Para outro endereço (dispositivo físico na mesma rede, por exemplo):

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
```

Permissões de rede já configuradas:

- **macOS**: `com.apple.security.network.client` nos entitlements.
- **Android**: `android.permission.INTERNET` e `usesCleartextTraffic="true"`.
- **iOS**: `NSAllowsLocalNetworking` no `Info.plist`.

Testes: `flutter test`.

---

## 9. Telas do Aplicativo

O app tem 4 abas na barra inferior, que compartilham estado pelo `PokedexController`.

1. **Pokédex** — `lib/screens/my_pokedex_screen.dart`: grade da coleção com favoritos (⭐ via `PATCH`),
   busca por nome ou apelido, filtro por tipo, ordenação, seleção de 2 a 6 Pokémon para comparar e
   soltura com confirmação.
2. **Buscar** — `lib/screens/search_capture_screen.dart`: consulta oficial por nome ou número, ficha com
   geração/região, altura, peso e status base (BST), e personalização do treinador antes da captura
   (apelido opcional, que assume o nome oficial quando fica vazio).
3. **Detalhes** — `lib/screens/pokemon_detail_screen.dart`: ficha completa, galeria (artwork oficial e
   sprite clássico), atributos base e edição via `PUT`.
4. **Comparar** — `lib/screens/comparison_screen.dart`: confronto 1x1 com vantagem elemental calculada pela
   tabela de tipos, barras divergentes por atributo e destaques táticos; com 3 a 6 Pokémon, exibe o
   comparativo agrupado.
