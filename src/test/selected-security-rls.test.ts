import { execFileSync } from 'node:child_process';
import { describe, expect, it } from 'vitest';

// Requires an explicitly supplied privileged test database, not the restricted
// Lovable sandbox connection. Never use the managed SUPABASE_DB_URL here.
describe.skipIf(!process.env.SECURITY_TEST_DATABASE_URL)('Selected database security rules', () => {
  it('blocks unrelated users and preserves owner, party, public sharing, and host access', () => {
    // Never place the connection string in process arguments or test output.
    const output = execFileSync('psql', ['-X', '-q', '-f', 'supabase/tests/selected-security-rls.sql'], {
      env: { ...process.env, PGDATABASE: process.env.SECURITY_TEST_DATABASE_URL },
      encoding: 'utf8',
      timeout: 60000,
    });
    expect(output).toContain('Selected security access tests passed; all fixtures rolled back.');
  }, 65000);
});