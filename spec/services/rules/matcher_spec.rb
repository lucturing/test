require 'rails_helper'

RSpec.describe Rules::Matcher do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', relationship: rel)
  end
  let(:tx) do
    create(:tran, account: account, amount_in_cents: 1234, name: 'Apple')
  end
  let(:rule) do
    create(
      :rule,
      account_ids: [account.id],
      creator: user,
      source: tx,
      effect: { 'category_id' => category.id },
      rule_type: 'category',
      created_at: 1.day.ago
    )
  end

  let(:subject) { described_class.new(tx: tx, rule: rule) }

  describe '#matches?' do
    context 'for a regexp rule' do
      it 'returns true if its a good match' do
        rule.update(name_criteria: tx.name.downcase)
        expect(subject.matches?).to eq true
      end

      it 'returns true for a partial match, even if bad' do
        rule.update(name_criteria: 'apple')
        tx.update(name: "Applebee's")
        expect(subject.matches?).to eq true
      end

      it 'returns false for a close, but bad match' do
        rule.update(name_criteria: 'apple')
        tx.update(name: 'Apps')
        expect(subject.matches?).to eq false
      end
    end

    context 'for pipe delimted rule' do
      before { rule.update(name_match_type: 'pipe_delimited') }

      it 'returns true for a good match' do
        tx.update(name: 'Trax Payroll dirdep')
        rule.update(name_criteria: 'trax|dirdep')
        expect(subject.matches?).to eq true
      end

      it 'returns false if its not a full match of the pipe content' do
        tx.update(name: 'Trax Payroll')
        rule.update(name_criteria: 'trax|dirdep')
        expect(subject.matches?).to eq false
      end

      it 'returns false if theres no good match' do
        tx.update(name: 'Zeta Direct Deposit')
        rule.update(name_criteria: 'trax|dirdep')
        expect(subject.matches?).to eq false
      end
    end

    context 'for exact match' do
      before { rule.update(name_match_type: 'exact') }

      it 'returns true if its a good match' do
        rule.update(name_criteria: tx.name.downcase)
        expect(subject.matches?).to eq true
      end

      it 'returns false for a not exact match' do
        rule.update(name_criteria: 'apple')
        tx.update(name: "Applebee's")
        expect(subject.matches?).to eq false
      end
    end
  end
end
