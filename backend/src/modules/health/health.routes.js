const { Router } = require('express');

function createHealthRouter({ checkDatabase }) {
  const router = Router();

  router.get('/', async (req, res) => {
    const databaseUp = await checkDatabase().then(
      () => true,
      () => false
    );
    res.status(databaseUp ? 200 : 503).json({
      status: databaseUp ? 'ok' : 'degraded',
      database: databaseUp ? 'up' : 'down',
    });
  });

  return router;
}

module.exports = { createHealthRouter };
