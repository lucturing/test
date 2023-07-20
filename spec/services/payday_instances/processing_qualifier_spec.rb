require 'rails_helper'

RSpec.describe PaydayInstances::ProcessingQualifier do
  let(:account) { create(:account, :with_limits) }
  let(:name) { 'My Paycheck' }
  let(:ris) do
    create(
      :recurring_item_stream,
      flow: 'paycheck',
      source: account,
      merchant_name: name
    )
  end
  let(:user) { account.users.first }
  let(:paycheck) do
    create(:paycheck, account: account, recurring_item_stream: ris)
  end
  let(:goal) { create(:goal, account: account) }
  let(:paycheck_rule) do
    create(:paycheck_rule, paycheck: paycheck).tap do |pr|
      pr.automation_disbursements.create(target: goal, amount_in_cents: 1000_00)
    end
  end
  let!(:payday_instance) do
    paycheck_rule
      .payday_instances
      .first
      .tap { |pi| pi.update(process_on: Date.current + 1.day) }
  end
  let!(:future_payday_instance) do
    paycheck_rule.payday_instances.create(process_on: 15.days.from_now)
  end

  let(:tx) do
    create(
      :tran,
      occurred_at: Date.today,
      amount_in_cents: 1200_00,
      direct_deposit: true,
      recurring_item_stream: ris,
      account: account,
      name: name
    )
  end
  subject { described_class.new(tx: tx) }

  describe '#processable_range' do
    it 'returns the expected range' do
      expect(subject.processable_range).to eq(
        5.days.ago.to_date..5.days.from_now.to_date
      )
    end
  end

  describe '#matching_instances' do
    context 'when one instance matches' do
      it 'returns the singular matching payday instance if found' do
        expect(subject.matching_instances).to eq [payday_instance]
      end

      it 'doesnt return the instance unless the tx is for enough money' do
        tx.update(amount_in_cents: 500_00)
        expect(subject.matching_instances).to eq []
        expect(payday_instance.reload.matched_nsf_tran_ids).to contain_exactly(
          tx.id.to_s
        )
      end
    end

    context 'when one instance matches and the tx isnt associated to the RIS' do
      it 'returns the singular matching payday instance if found' do
        tx.update(recurring_item_stream: nil)
        expect(subject.matching_instances).to eq [payday_instance]
      end
    end

    context 'when none match' do
      before { payday_instance.update(process_on: 6.days.ago) }

      it 'returns an empty array' do
        expect(subject.matching_instances).to eq []
      end
    end

    context 'when multiple instances match' do
      let!(:second_payday_instance) do
        create(
          :payday_instance,
          paycheck_rule: paycheck_rule,
          process_on: 1.day.ago
        )
      end

      it 'returns the singular matching payday instances if found' do
        expect(subject.matching_instances).to match_array [
                      payday_instance,
                      second_payday_instance
                    ]
      end

      it 'doesnt return already processed instances' do
        second_payday_instance.update(processed_at: Time.current)
        expect(subject.matching_instances).to eq [payday_instance]
      end
    end
  end
end
