# == Schema Information
#
# Table name: paycheck_rules
#
#  id                       :bigint           not null, primary key
#  deleted_at               :datetime
#  deleter_type             :string
#  deprecated_disbursements :jsonb
#  paycheck_cycle           :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  deleter_id               :integer
#  paycheck_id              :bigint           not null
#
# Indexes
#
#  index_paycheck_rules_on_paycheck_id  (paycheck_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#
require 'rails_helper'

RSpec.describe PaycheckRule, type: :model do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:goal) { create(:goal, account: account) }
  let(:disbursements) do
    [
      { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 9999_99 },
      { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
    ]
  end
  let(:paycheck_rule) do
    build(:paycheck_rule, paycheck: paycheck, disbursements: disbursements)
  end

  describe '#create_payday_instances' do
    it 'is called on created' do
      expect(paycheck_rule).to receive(:create_payday_instances)
      paycheck_rule.save
    end

    it 'triggers the upserter' do
      up = PaydayInstances::Upserter.new(paycheck_rule: paycheck_rule)
      expect(up).to receive(:process)
      expect(PaydayInstances::Upserter).to receive(:new)
        .with(paycheck_rule: paycheck_rule)
        .and_return(up)
      paycheck_rule.create_payday_instances
    end
  end
end
