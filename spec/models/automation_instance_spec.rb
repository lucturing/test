# == Schema Information
#
# Table name: automation_instances
#
#  id                       :bigint           not null, primary key
#  deprecated_disbursements :jsonb
#  deprecated_results       :jsonb            not null
#  error_message            :string
#  fallback_amount_in_cents :integer
#  fallback_used            :boolean          default(FALSE), not null
#  manual_processor_type    :string
#  matched_nsf_tran_ids     :text             default([]), not null, is an Array
#  notifications_sent_at    :datetime
#  process_on               :date             not null
#  processed_at             :datetime
#  status                   :string           default("pending"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  automation_id            :bigint           not null
#  automation_rule_id       :bigint           not null
#  manual_processor_id      :integer
#  tran_id                  :integer
#
# Indexes
#
#  index_automation_instances_on_automation_id                      (automation_id)
#  index_automation_instances_on_automation_rule_id                 (automation_rule_id)
#  index_automation_instances_on_automation_rule_id_and_process_on  (automation_rule_id,process_on) UNIQUE
#  index_automation_instances_on_notifications_sent_at              (notifications_sent_at)
#  index_automation_instances_on_tran_id                            (tran_id)
#
# Foreign Keys
#
#  fk_rails_...  (automation_id => automations.id)
#  fk_rails_...  (automation_rule_id => automation_rules.id)
#
require 'rails_helper'

RSpec.describe AutomationInstance, type: :model do
  let(:account) { create(:account) }
  let(:goal) { create(:goal, account:) }
  let(:automation) { create(:automation, account:) }
  let(:rule) do
    create(:automation_rule, :skip_payday_generation, automation:)
  end
  let(:automation_instance) do
    create(
      :automation_instance,
      process_on: Date.current,
      automation_rule: rule,
      automation:
    ).tap do |pi|
      pi.automation_disbursements.create(target: goal, amount_in_cents: 100)
    end
  end

  describe '#matching_trans_with_low_amount' do
    context 'when no trans are associated with the related RecurringItemStream' do
      it 'returns an empty array' do
        expect(automation_instance.matching_trans_with_low_amount).to be_empty
      end
    end

    context 'when at least one transaction is recorded as NSF' do
      let!(:tran) do
        create(
          :tran,
          amount_in_cents: 99,
          occurred_at: 3.days.ago,
          recurring_item_stream: automation.recurring_item_stream
        )
      end

      before do
        automation_instance.update(matched_nsf_tran_ids: [tran.id.to_s])
      end

      it 'returns associated transactions' do
        expect(
          automation_instance.matching_trans_with_low_amount
        ).to contain_exactly(tran)
      end
    end
  end

  context 'when parent payday status transitions to deleted' do
    it 'updates instance status' do
      expect { Automations::Destroyer.new(automation:).process }.to(
        change { automation_instance.reload.status }
          .from(AutomationInstance::PENDING)
          .to(AutomationInstance::CANCELED)
      )
    end

    it 'expires all future payday instance possible trans' do
      expect { Automations::Destroyer.new(automation:).process }.to(
        change { automation_instance.possible_trans.not_expired.reload.count }
          .from(1)
          .to(0)
      )
    end

    it 'resolves the related prediction item' do
      expect { Automations::Destroyer.new(automation:).process }.to(
        change { automation_instance.prediction_item.reload.resolved? }
          .from(false)
          .to(true)
      )
    end
  end
end
