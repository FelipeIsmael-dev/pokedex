function send(res, status, schema, payload) {
  res.status(status).json(schema.parse(payload));
}

module.exports = { send };
