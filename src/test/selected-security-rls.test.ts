import { execFileSync } from 'node:child_process';
import { describe, expect, it } from 'vitest';

describe.skipIf(!process.env.SUPABASE_DB_URL)('Selected database security rules', () => {
  it('blocks unrelated users and preserves owner, party, public sharing, and host access', () => {
    // Never place the connection string in process arguments or test output.
    const output = execFileSync('psql', ['-X', '-q', '-f', 'supabase/tests/selected-security-rls.sql'], {
      env: { ...process.env, PGDATABASE: process.env.SUPABASE_DB_URL },
      encoding: 'utf8',
      timeout: 60000,
    });
    expect(output).toContain('Selected security access tests passed; all fixtures rolled back.');
  }, 65000);
});