const {version} = require("../src/status");
module.exports = (_req, res) => {
  res.setHeader("Cache-Control", "no-store");
  res.status(200).json(version());
};
