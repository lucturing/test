# == Schema Information
#
# Table name: payday_instances
#
#  id                       :bigint           not null, primary key
#  deprecated_disbursements :jsonb
#  deprecated_results       :jsonb            not null
#  manual_processor_type    :string
#  matched_nsf_tran_ids     :text             default([]), not null, is an Array
#  process_on               :date
#  processed_at             :datetime
#  status                   :string           default("pending"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  manual_processor_id      :integer
#  paycheck_id              :bigint           not null
#  paycheck_rule_id         :bigint           not null
#  tran_id                  :integer
#
# Indexes
#
#  index_payday_instances_on_paycheck_id                      (paycheck_id)
#  index_payday_instances_on_paycheck_rule_id                 (paycheck_rule_id)
#  index_payday_instances_on_paycheck_rule_id_and_process_on  (paycheck_rule_id,process_on) UNIQUE
#  index_payday_instances_on_tran_id                          (tran_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#  fk_rails_...  (paycheck_rule_id => paycheck_rules.id)
#
require 'rails_helper'

RSpec.describe PaydayInstance, type: :model do
  let(:account) { create(:account) }
  let(:goal) { create(:goal, account: account) }
  let(:paycheck) { create(:paycheck, :with_stream, account: account) }
  let(:rule) do
    create(:paycheck_rule, :skip_payday_generation, paycheck: paycheck)
  end
  let(:payday_instance) do
    create(
      :payday_instance,
      process_on: Date.current,
      paycheck_rule: rule,
      paycheck: paycheck
    ).tap do |pi|
      pi.automation_disbursements.create(target: goal, amount_in_cents: 100)
    end
  end

  describe '#matching_trans_with_low_amount' do
    context 'when no trans are associated with the related RecurringItemStream' do
      it 'returns an empty array' do
        expect(payday_instance.matching_trans_with_low_amount).to be_empty
      end
    end

    context 'when at least one transaction is recorded as NSF' do
      let!(:tran) do
        create(
          :tran,
          amount_in_cents: 99,
          occurred_at: 3.days.ago,
          recurring_item_stream: paycheck.recurring_item_stream
        )
      end

      before { payday_instance.update(matched_nsf_tran_ids: [tran.id.to_s]) }

      it 'returns associated transactions' do
        expect(
          payday_instance.matching_trans_with_low_amount
        ).to contain_exactly(tran)
      end
    end
  end

  context 'when parent payday status transitions to deleted' do
    it 'updates instance status' do
      expect { Paychecks::Destroyer.new(paycheck: paycheck).process }.to(
        change { payday_instance.reload.status }
          .from(PaydayInstance::PENDING)
          .to(PaydayInstance::CANCELED)
      )
    end

    it 'expires all future payday instance possible trans' do
      expect { Paychecks::Destroyer.new(paycheck: paycheck).process }.to(
        change { payday_instance.possible_trans.not_expired.reload.count }
          .from(1)
          .to(0)
      )
    end

    it 'resolves the related prediction item' do
      expect { Paychecks::Destroyer.new(paycheck: paycheck).process }.to(
        change { payday_instance.prediction_item.reload.resolved? }
          .from(false)
          .to(true)
      )
    end
  end
end
