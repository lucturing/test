require 'rails_helper'

RSpec.describe Rules::Creator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', relationship: rel)
  end
  let(:tx) { create(:tran, account: account, category_id: category.id) }

  let(:rule_type) { 'category' }
  let(:subject) do
    described_class.new(tx: tx, rule_type: rule_type, user: user)
  end

  let(:bcp) do
    create(
      :bill_counterparty,
      name: 'test vendor', creator: user, account: account
    )
  end
  let(:bill) do
    create(
      :bill,
      creator: user,
      day_one: Date.today.day,
      frequency: 'monthly',
      bill_counterparty: bcp,
      starts_on: Date.today,
      account: account
    )
  end
  let(:bp) { bill.bill_payments.first }
  let(:goal) { create(:goal, creator: user, users: [user]) }

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'builds the rule' do
      expect(subject.rule).to be_a Rule
      expect(subject.rule.account_ids).to eq [account.id.to_s]
      expect(subject.rule.name_criteria).to eq tx.name.downcase
      expect(subject.rule.name_match_type).to eq 'regexp'
      expect(subject.rule.rule_type).to eq rule_type
      expect(subject.rule.source).to eq tx
      expect(subject.rule.creator).to eq user
    end
  end

  describe '#create' do
    context 'for spend_from_bill rule' do
      let(:rule_type) { 'spend_from_bill' }

      before { tx.update(bill_payment_id: bp.id) }

      it 'saves the rule with the correct effect' do
        expect { subject.create }.to change(Rule, :count).by(1)
        expect(subject.rule.effect).to eq({ 'bill_id' => bill.id })
      end

      it 'records an error if the tx doesnt have a bill payment' do
        tx.update(bill_payment_id: nil)
        expect { subject.create }.to change(Rule, :count).by(0)
        expect(subject.errors).to eq [
             { bill_payment_id: 'Must belong to a bill payment from a bill' }
           ]
      end

      it 'records an error if another active spend_from_bill rule exists for the account' do
        existing =
          described_class.new(tx: tx, rule_type: rule_type, user: user).create
        expect { subject.create }.to change(Rule, :count).by(0)
        expect(subject.errors).to eq [
             {
               rule_type:
                 "A 'spend from' rule already exists for the name #{
                   tx.name
                 } for this account."
             }
           ]
      end

      it 'doesnt record an error if another spend_from_bill rule exists thats inactive for the account' do
        existing =
          described_class.new(tx: tx, rule_type: rule_type, user: user).create
        existing.update(deactivated_at: Time.current)
        expect { subject.create }.to change(Rule, :count).by(1)
        expect(subject.errors).to eq []
      end

      it 'records an error if a spend_from_goal rule exists for the account' do
        tx.update(goal_id: goal.id)
        existing =
          described_class.new(tx: tx, rule_type: 'spend_from_goal', user: user)
            .create
        expect { subject.create }.to change(Rule, :count).by(0)
        expect(subject.errors).to eq [
             {
               rule_type:
                 "A 'spend from' rule already exists for the name #{
                   tx.name
                 } for this account."
             }
           ]
      end
    end

    context 'for spend_from_goal rule' do
      let(:rule_type) { 'spend_from_goal' }

      before { tx.update(goal_id: goal.id) }

      it 'saves the rule with the correct effect' do
        expect { subject.create }.to change(Rule, :count).by(1)
        expect(subject.rule.effect).to eq({ 'goal_id' => goal.id })
      end

      it 'records an error if the tx doesnt have a goal' do
        tx.update(goal_id: nil)
        expect { subject.create }.to change(Rule, :count).by(0)
        expect(subject.errors).to eq [{ goal_id: 'Must be an active goal' }]
      end

      it 'records an error if the tx has a goal thats inactive' do
        goal.update(archived_at: Time.current)
        expect { subject.create }.to change(Rule, :count).by(0)
        expect(subject.errors).to eq [{ goal_id: 'Must be an active goal' }]
      end

      it 'records an error if the tx has a goal thats not yours (griefing)' do
        other_user = create(:user)
        goal2 = create(:goal, creator: other_user, users: [other_user])
        tx.update(goal_id: goal2.id)
        expect { subject.create }.to change(Rule, :count).by(0)
        expect(subject.errors).to eq [{ goal_id: 'Must be one of your goals' }]
      end
    end
  end
end
