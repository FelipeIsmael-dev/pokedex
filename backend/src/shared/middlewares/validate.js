const { ValidationError } = require('../errors');

const REQUEST_PARTS = ['params', 'query', 'body'];

function formatIssue(part, issue) {
  return {
    field: [part, ...issue.path.map(String)].join('.'),
    message: issue.message,
  };
}

function validate(schemas) {
  return (req, res, next) => {
    const validated = {};
    const issues = [];

    for (const part of REQUEST_PARTS) {
      const schema = schemas[part];
      if (!schema) continue;

      const result = schema.safeParse(req[part] ?? {});
      if (result.success) {
        validated[part] = result.data;
      } else {
        issues.push(...result.error.issues.map((issue) => formatIssue(part, issue)));
      }
    }

    if (issues.length > 0) return next(new ValidationError(issues));

    req.validated = validated;
    return next();
  };
}

module.exports = { validate };
