require 'rails_helper'

RSpec.describe Transactions::Enricher do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:category) do
    create(
      :category,
      name: 'test',
      grouping: 'spend',
      relationship: relationship
    )
  end
  let!(:card) { create(:card, account: account, status: 'active') }
  let(:t1) { create(:tran, account: account, amount_in_cents: 10_000) }
  let(:t2) { create(:tran, account: account, amount_in_cents: -10_000) }

  let(:subject) do
    described_class.new(account: account, transactions: [t1, t2])
  end

  before do
    user.team_memberships.update_all(push_new_charges: true)
    partner.team_memberships.update_all(push_new_charges: true)
    allow(account).to receive(:issue_cards).and_return true
    allow_any_instance_of(Transactions::Bureau).to receive(
      :enrich
    ).and_return OpenStruct.new(data: OpenStruct.new)
  end

  describe '#new' do
    it 'requires an account and transactions arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(account: account)
      }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'applies rules' do
      expect(subject).to receive(:apply_rules).and_call_original
      subject.process
    end

    it 'enriches from bureau' do
      expect(subject).to receive(:enrich_from_bureau)
      subject.process
    end
  end

  describe '#flag_direct_deposits' do
    context 'with direct deposits' do
      let(:t1) do
        create :tran,
               amount_in_cents: 25_00,
               original_category: 'paycheck',
               direct_deposit: true
      end

      it 'flags txes' do
        subject.process
        expect(t1.reload.direct_deposit).to be true
        expect(t2.reload.direct_deposit).to be false
      end

      it 'updates account #first_direct_deposit_at' do
        expect { subject.process }.to change {
            account.reload.first_direct_deposit_at
          }
          .from(nil)
          .to(a_kind_of(Time))
      end

      it 'doesnt update account #qualified_for_referral_full_conversion_at for a small tx' do
        expect { subject.process }.to_not(
          change { account.reload.qualified_for_referral_full_conversion_at }
        )
      end

      it 'triggers the tier qualifier' do
        dd =
          Tiers::Manager.new(
            obj: t1.account,
            tier: 'direct_deposit',
            opts: {
              tran_id: t1.id
            }
          )
        expect(dd).to receive(:process).and_call_original
        expect(Tiers::Manager).to receive(:new).with(
          obj: t1.account,
          tier: 'direct_deposit',
          opts: {
            tran_id: t1.id
          }
        ).and_return dd
        subject.process
      end
    end

    context 'with a large enough direct deposit' do
      let(:t1) do
        create :tran,
               amount_in_cents: 200_00,
               original_category: 'paycheck',
               direct_deposit: true
      end
      it 'updates account #qualified_for_referral_full_conversion_at' do
        expect { subject.process }.to change {
            account.reload.qualified_for_referral_full_conversion_at
          }
          .from(nil)
          .to(a_kind_of(Time))
      end
    end
  end

  describe '#assign_card_events' do
    let(:trace_id) { SecureRandom.uuid }
    context 'no external trace ID' do
      it 'assigns no card events' do
        expect { subject.process }.to_not(
          change { [t1, t2].map { |t| t.reload.card_events.to_a } }
        )
      end
    end

    context 'w/external trace ID & no card events' do
      before { t1.update!(external_trace_id: trace_id) }
      it 'assigns no card events' do
        expect { subject.process }.to_not(
          change { [t1, t2].map { |t| t.reload.card_events.to_a } }
        )
      end
    end

    context 'w/external trace ID & matching card events' do
      let!(:card_event) { create :card_event, :auth_clear, trace_id: trace_id }
      before { t1.update!(external_trace_id: trace_id) }

      it 'assigns no card events' do
        expect { subject.process }.to(
          change { [t1, t2].map { |t| t.reload.card_events.to_a } }
            .from([[], []])
            .to([[card_event], []])
        )
      end
    end
  end

  describe '#apply_rules' do
    context 'for an account with no rules' do
      it 'does nothing if the account has no rules' do
        expect(Rules::Matcher).to_not receive(:new)
        subject.apply_rules
      end
    end

    context 'for an account with rules' do
      let(:subject) do
        described_class.new(account: account, transactions: [t1])
      end
      let!(:rule) do
        create(
          :rule,
          account_ids: [account.id],
          creator: user,
          source: t1,
          effect: {
            'category_id' => category.id
          },
          rule_type: 'category',
          name_criteria: t1.name.downcase,
          created_at: 5.minutes.ago
        )
      end

      it 'applies the rule if it matches' do
        matcher = Rules::Matcher.new(tx: t1, rule: rule)
        expect(matcher).to receive(:matches?).and_call_original
        expect(Rules::Matcher).to receive(:new).with(
          tx: t1,
          rule: rule
        ).and_return matcher
        applier = Rules::Applier.new(tx: t1, rule: rule)
        expect(applier).to receive(:process).and_call_original
        expect(Rules::Applier).to receive(:new).with(
          tx: t1,
          rule: rule
        ).and_return applier
        subject.process
        expect(t1.reload.applied_rule_ids).to eq [rule.id]
      end

      it 'doesnt apply the rule if it doesnt match' do
        matcher = Rules::Matcher.new(tx: t1, rule: rule)
        expect(matcher).to receive(:matches?).and_return false
        expect(Rules::Matcher).to receive(:new).with(
          tx: t1,
          rule: rule
        ).and_return matcher
        expect(Rules::Applier).to_not receive(:new)
        subject.process
        expect(t1.reload.applied_rule_ids).to eq []
      end
    end
  end
end
