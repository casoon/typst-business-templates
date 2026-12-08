// The template package as one JSON object (virtual path → source), the virtual file system the
// playground hands to the typstgen Wasm build. Built from templates/, so it never drifts from the
// package.
const files = import.meta.glob('../../../templates/**/*.{typ,json}', {
  query: '?raw',
  import: 'default',
  eager: true,
}) as Record<string, string>;

export function GET() {
  const bundle: Record<string, string> = {};
  for (const [path, source] of Object.entries(files)) {
    bundle[path.replace('../../../', '')] = source;
  }
  return new Response(JSON.stringify(bundle), { headers: { 'Content-Type': 'application/json' } });
}
