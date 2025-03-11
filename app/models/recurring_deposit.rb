# == Schema Information
#
# Table name: automations
#
#  id                          :bigint           not null, primary key
#  activated_at                :datetime
#  amount_in_cents             :integer
#  cached_schedule             :jsonb
#  day_one                     :integer          not null
#  day_two                     :integer
#  deleted_at                  :datetime
#  deleted_by_feature_disabler :boolean          default(FALSE), not null
#  deleter_type                :string
#  disbursement_strategy       :string           default("user_defined"), not null
#  fallback_to_ats             :boolean          default(FALSE), not null
#  frequency                   :string           not null
#  name                        :string
#  source_type                 :string
#  starts_on                   :date
#  type                        :string           default("Paycheck"), not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  account_id                  :bigint           not null
#  creator_id                  :bigint           not null
#  deleter_id                  :integer
#  owner_id                    :bigint
#  recurring_item_stream_id    :integer
#  replaced_automation_id      :integer
#  source_id                   :bigint
#
# Indexes
#
#  index_automations_on_account_id                 (account_id)
#  index_automations_on_cached_schedule            (cached_schedule) USING gin
#  index_automations_on_creator_id                 (creator_id)
#  index_automations_on_deleted_at                 (deleted_at)
#  index_automations_on_owner_id                   (owner_id)
#  index_automations_on_recurring_item_stream_id   (recurring_item_stream_id)
#  index_automations_on_replaced_automation_id     (replaced_automation_id)
#  index_automations_on_source_type_and_source_id  (source_type,source_id)
#  index_automations_on_type                       (type)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (owner_id => users.id)
#
class RecurringDeposit < Automation
  scope :from_recurring_transfer, -> { where(source_type: 'RecurringTransfer') }
  scope :from_transaction, -> { where(source_type: 'Tran') }
  scope :from_automation_disbursement,
        -> { where(source_type: 'AutomationDisbursement') }

  # These allow eager-loading from the source polymorphic association... BUT
  # Use these only in tandem with the scopes above, lest ye
  # risk a record from the wrong table with a matching ID
  belongs_to :recurring_transfer, foreign_key: :source_id, optional: true
  belongs_to :tran, foreign_key: :source_id, optional: true
  belongs_to :automation_disbursement, foreign_key: :source_id, optional: true
end
