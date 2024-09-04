require 'rails_helper'

RSpec.describe Rules::CardCreator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card) { create(:card, :virtual, account:, user:) }

  let(:category) do
    create(:category, name: 'test', grouping: 'spend', team: account.team)
  end

  let(:subject) do
    described_class.new(card:, category:, user:)
  end

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#build' do
    it 'builds the rule' do
      subject.build
      expect(subject.rule).to be_a Rule
      expect(subject.rule.account_ids).to eq [account.id.to_s]
      expect(subject.rule.name_criteria).to eq card.name
      expect(subject.rule.name_match_type).to eq 'card'
      expect(subject.rule.rule_type).to eq 'card_category'
      expect(subject.rule.source).to eq card
      expect(subject.rule.creator).to eq user
    end
  end

  describe '#create' do
    context 'for card_cateogry rule' do
      it 'saves the rule with the correct effect' do
        expect { subject.create }.to change(Rule, :count).by(1)
        expect(subject.rule.effect).to eq({ 'category_id' => category.id })
      end

      it 'records an error if the card belongs to someone whos not the creator' do
        other_user = create(:user)
        creator =
          described_class.new(card:, category:, user: other_user)
        expect { creator.create }.to change(Rule, :count).by(0)
        expect(creator.errors).to eq [
          { card_id: 'Only the card owner can set the rules.' }
        ]
      end

      it 'marks the card as a Cards+ card if it is not already' do
        card.update(cards_plus: false)
        subject.create
        expect(card.reload.cards_plus).to eq true
      end
    end
  end
end
