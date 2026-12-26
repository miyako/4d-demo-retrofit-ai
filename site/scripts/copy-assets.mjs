// The sample PDFs have one home (docs/evidence/samples); the site serves a copy.
import { cpSync, mkdirSync } from 'node:fs';
mkdirSync(new URL('../public/samples/', import.meta.url), { recursive: true });
cpSync(new URL('../../docs/evidence/samples/', import.meta.url), new URL('../public/samples/', import.meta.url), { recursive: true });
