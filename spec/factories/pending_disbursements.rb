# == Schema Information
#
# Table name: pending_disbursements
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  error_message   :string
#  process_on      :date             not null
#  processed_at    :datetime
#  source_type     :string           not null
#  target_type     :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  source_id       :integer          not null
#  target_id       :integer          not null
#  tran_id         :integer          not null
#  transfer_id     :integer
#
# Indexes
#
#  index_pending_disbursements_on_process_on                 (process_on)
#  index_pending_disbursements_on_processed_at               (processed_at)
#  index_pending_disbursements_on_source_id_and_source_type  (source_id,source_type)
#  index_pending_disbursements_on_target_type_and_target_id  (target_type,target_id)
#  index_pending_disbursements_on_tran_id                    (tran_id)
#  index_pending_disbursements_on_transfer_id                (transfer_id)
#  pending_disb_tran_target_uniq                             (tran_id,target_type,target_id) UNIQUE
#
FactoryBot.define do
  factory :pending_disbursement do
  end
end
