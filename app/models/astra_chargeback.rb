# == Schema Information
#
# Table name: astra_chargebacks
#
#  id                                :bigint           not null, primary key
#  action_status                     :string           not null
#  astra_created_at                  :datetime
#  astra_updated_at                  :datetime
#  exception_code                    :string
#  exception_date                    :date
#  exception_description             :string
#  exception_settled_amount_in_cents :integer
#  exception_type                    :string
#  original_creation_date            :date
#  original_processed_date           :date
#  original_settled_amount_in_cents  :integer
#  status_date                       :date
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#  astra_transfer_id                 :integer          not null
#  astra_user_id                     :string
#  cb_id                             :string           not null
#  exception_id                      :string
#  merchant_reference_id             :string
#  network_id                        :string
#
# Indexes
#
#  index_astra_chargebacks_on_astra_transfer_id  (astra_transfer_id)
#  index_astra_chargebacks_on_cb_id              (cb_id) UNIQUE
#
class AstraChargeback < ApplicationRecord
  belongs_to :astra_transfer,
             foreign_key: :astra_transfer_id,
             primary_key: :astra_id
end
