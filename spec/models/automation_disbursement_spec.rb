# == Schema Information
#
# Table name: automation_disbursements
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer
#  error_message            :string
#  fulfillment_status       :string           default("pending")
#  priority                 :integer          default(0)
#  realized_amount_in_cents :integer
#  source_type              :string
#  target_type              :string
#  transfer_context         :string           default("transfer"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  source_id                :integer
#  target_id                :integer
#  transfer_id              :integer
#  zeta_payee_id            :integer
#
# Indexes
#
#  index_automation_disbursements_on_priority                   (priority)
#  index_automation_disbursements_on_source_type_and_source_id  (source_type,source_id)
#  index_automation_disbursements_on_target_type_and_target_id  (target_type,target_id)
#  index_automation_disbursements_on_transfer_id                (transfer_id)
#  unique_automation_disbursements                              (source_type,source_id,target_type,target_id) UNIQUE
#
require 'rails_helper'

RSpec.describe AutomationDisbursement, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
