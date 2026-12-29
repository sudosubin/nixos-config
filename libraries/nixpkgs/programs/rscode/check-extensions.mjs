import { basename, dirname, resolve } from "node:path";

const [src, vscode] = process.argv.slice(2);
const { fetchedBuiltinNames, inertPackages, ownBuiltins, shippedBuiltins } = await import(`${src}/port/tools/package/shipped-files.ts`);
const builtins = [
  ...shippedBuiltins(`${vscode}/extensions`),
  ...ownBuiltins("product.json", `${vscode}/extensions`),
  ...fetchedBuiltinNames(`${vscode}/product.json`, `${src}/port/product.json`),
];
const entrypoints = [
  resolve("out-exthost/bootstrap-exthost.js"),
  resolve("extensions/typescript-language-features/out/tsrs-client.js"),
];
for (const builtin of builtins) {
  const dir = resolve("extensions", basename(builtin));
  const { main } = await Bun.file(resolve(dir, "package.json")).json();
  if (main) entrypoints.push(resolve(dir, main));
}

// Resolve imports without running extensions that need the live VS Code API.
await Bun.build({
  entrypoints,
  target: "bun",
  conditions: ["module-sync"],
  external: ["vscode", "@vscode/internal-github", "@vscode/windows-*", ...inertPackages],
  write: false,
});
console.log(`Checked ${builtins.length} built-ins and ${entrypoints.length} entrypoints`);

// TS server plugins load the shared SDK dynamically.
require(resolve("extensions/node_modules/typescript"));

// Load both binaries and their packages to catch missing or incompatible addons.
const addons = new Bun.Glob("**/{binding.gyp,*.node}");
for (const file of addons.scanSync({ absolute: true, dot: true })) {
  require(file.endsWith(".node") ? file : dirname(file));
}
