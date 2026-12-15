// Runs the web edition's logic tests in Node (used by CI):
//   node webapp/tests/run-node.mjs
import { runAll } from './core-tests.js';

const { passed, failed, total } = runAll();
for (const failure of failed) {
  console.error(`FAIL ${failure.name}\n${failure.message}\n`);
}
console.log(`${passed}/${total} tests passed`);
process.exit(failed.length === 0 ? 0 : 1);
