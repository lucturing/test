# == Schema Information
#
# Table name: automation_disbursements
#
#  id               :bigint           not null, primary key
#  amount_in_cents  :integer
#  error_message    :string
#  priority         :integer          default(0)
#  source_type      :string
#  target_type      :string
#  transfer_context :string           default("transfer"), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  source_id        :integer
#  target_id        :integer
#  transfer_id      :integer
#  zeta_payee_id    :integer
#
# Indexes
#
#  index_automation_disbursements_on_priority                   (priority)
#  index_automation_disbursements_on_source_type_and_source_id  (source_type,source_id)
#  index_automation_disbursements_on_target_type_and_target_id  (target_type,target_id)
#  index_automation_disbursements_on_transfer_id                (transfer_id)
#  unique_automation_disbursements                              (source_type,source_id,target_type,target_id) UNIQUE
#
class AutomationDisbursement < ApplicationRecord
  belongs_to :source, polymorphic: true
  belongs_to :target, polymorphic: true
  belongs_to :zeta_payee, optional: true, class_name: 'User'
  belongs_to :transfer, optional: true

  validates_presence_of :source_id,
                        :source_type,
                        :target_id,
                        :target_type,
                        :amount_in_cents
  validates :amount_in_cents, numericality: { greater_than: 0 }

  after_save :update_predictions
  after_destroy :update_predictions

  def update_predictions
    source.reload.run_predictions if source.respond_to?(:run_predictions)
  end
end
