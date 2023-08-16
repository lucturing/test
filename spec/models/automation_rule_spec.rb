# == Schema Information
#
# Table name: automation_rules
#
#  id                       :bigint           not null, primary key
#  automation_cycle         :string           not null
#  deleted_at               :datetime
#  deleter_type             :string
#  deprecated_disbursements :jsonb
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  automation_id            :bigint           not null
#  deleter_id               :integer
#
# Indexes
#
#  index_automation_rules_on_automation_id  (automation_id)
#
# Foreign Keys
#
#  fk_rails_...  (automation_id => automations.id)
#
require 'rails_helper'

RSpec.describe AutomationRule, type: :model do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:automation) { create(:automation, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:goal) { create(:goal, account: account) }

  let(:automation_rule) { build(:automation_rule, automation: automation) }

  describe '#create_automation_instances' do
    it 'is called on created' do
      expect(automation_rule).to receive(:create_automation_instances)
      automation_rule.save
    end

    it 'triggers the upserter' do
      up = AutomationInstances::Upserter.new(automation_rule: automation_rule)
      expect(up).to receive(:process)
      expect(AutomationInstances::Upserter).to receive(:new)
        .with(automation_rule: automation_rule)
        .and_return(up)
      automation_rule.create_automation_instances
    end
  end
end
