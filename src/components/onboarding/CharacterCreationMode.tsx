import { Zap, ListChecks } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';

export type CreationMode = 'regular' | 'quick';

export function CharacterCreationMode({ mode, onChange }: {
  mode: CreationMode;
  onChange: (mode: CreationMode) => void;
}) {
  return (
    <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 mb-6" role="group" aria-label="Character creation options">
      <Button variant={mode === 'quick' ? 'default' : 'outline'} aria-pressed={mode === 'quick'} onClick={() => onChange('quick')}>
        <Zap className="w-4 h-4 mr-2" /> Quick character concept
      </Button>
      <Button variant={mode === 'regular' ? 'default' : 'outline'} aria-pressed={mode === 'regular'} onClick={() => onChange('regular')}>
        <ListChecks className="w-4 h-4 mr-2" /> Regular character creation
      </Button>
    </div>
  );
}

export function QuickCharacterFields({ name, power, notes, onChange }: {
  name: string;
  power: string;
  notes: string;
  onChange: (field: 'name' | 'power' | 'notes', value: string) => void;
}) {
  return (
    <div className="space-y-5">
      <h2 className="text-xl font-semibold">Quick character concept</h2>
      <div className="space-y-2">
        <Label htmlFor="quick-character-name">Name</Label>
        <Input id="quick-character-name" value={name} onChange={(e) => onChange('name', e.target.value)} placeholder="Character name" required />
      </div>
      <div className="space-y-2">
        <Label htmlFor="quick-character-power">Power</Label>
        <Textarea id="quick-character-power" value={power} onChange={(e) => onChange('power', e.target.value)} placeholder="Their power, skill, or ability" rows={3} />
      </div>
      <div className="space-y-2">
        <Label htmlFor="quick-character-notes">Quick notes</Label>
        <Textarea id="quick-character-notes" value={notes} onChange={(e) => onChange('notes', e.target.value)} placeholder="Personality, background, limits, or a few ideas" rows={4} />
      </div>
    </div>
  );
}