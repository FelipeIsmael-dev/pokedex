require('dotenv').config();

const express = require('express');
const cors = require('cors');

const pokemonsRouter = require('./routes/pokemons');
const myPokemonsRouter = require('./routes/myPokemons');

const app = express();
const PORT = process.env.PORT || 3000;

// Allow-Origin: * so Flutter Web / browsers can call the API without proxying.
app.use(cors({ origin: '*' }));
app.use(express.json());

app.get('/', (req, res) => {
  res.json({
    name: 'Pokedex BFF',
    externalApi: process.env.POKEAPI_BASE_URL || 'https://pokeapi.co/api/v2',
    endpoints: [
      'GET    /api/pokemons/search/:nameOrId',
      'GET    /api/my-pokemons',
      'GET    /api/my-pokemons/:id',
      'POST   /api/my-pokemons',
      'PUT    /api/my-pokemons/:id',
      'DELETE /api/my-pokemons/:id',
      'GET    /api/my-pokemons/compare?ids=1,2',
    ],
  });
});

app.use('/api/pokemons', pokemonsRouter);
app.use('/api/my-pokemons', myPokemonsRouter);

app.use((req, res) => {
  res.status(404).json({ error: `Rota nao encontrada: ${req.method} ${req.originalUrl}` });
});

app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).json({ error: 'Erro interno no servidor.' });
});

app.listen(PORT, () => {
  console.log(`Pokedex BFF rodando em http://localhost:${PORT}`);
});
