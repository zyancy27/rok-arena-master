import { describe, expect, it } from 'vitest';
import { EMPTY_DRAFT, mergeIntoCharacterInsert } from './draft-store';
import { EMPTY_GUIDED_DRAFT, guidedDraftToCharacterInsert } from './guided-create-store';

describe('Quick character concept', () => {
  it('preserves the guest name, power, and quick notes without parsing', () => {
    const row = mergeIntoCharacterInsert({
      ...EMPTY_DRAFT,
      creationMode: 'quick',
      basicInfo: { ...EMPTY_DRAFT.basicInfo, name: 'Mara', shortDescription: 'Protective courier; fears deep water.' },
      parsed: { powers: 'Redirects sound waves' },
    }, 'guest-owner');
    expect(row.name).toBe('Mara');
    expect(row.powers).toBe('Redirects sound waves');
    expect(row.lore).toBe('Protective courier; fears deep water.');
    expect(row.user_id).toBe('guest-owner');
  });

  it('preserves signed-in quick concept fields and existing regular details', () => {
    const row = guidedDraftToCharacterInsert({
      ...EMPTY_GUIDED_DRAFT,
      creationMode: 'quick',
      name: 'Mara', powers: 'Redirects sound waves', extra_notes: 'Protective courier; fears deep water.',
      personality: 'Patient',
    }, 'owner');
    expect(row.name).toBe('Mara');
    expect(row.powers).toBe('Redirects sound waves');
    expect(row.lore).toBe('Extra notes:\nProtective courier; fears deep water.');
    expect(row.personality).toBe('Patient');
    expect(row.user_id).toBe('owner');
  });
});