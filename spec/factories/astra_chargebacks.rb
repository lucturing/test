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
FactoryBot.define do
  factory :astra_chargeback do
    astra_transfer_id { 1 }
    action_status { "MyString" }
    cb_id { "MyString" }
    astra_created_at { "2024-01-26 11:17:34" }
    exception_code { "MyString" }
    exception_date { "2024-01-26" }
    exception_description { "MyString" }
    exception_id { "MyString" }
    exception_settled_amount { "9.99" }
    exception_type { "MyString" }
    merchange_reference_id { "MyString" }
    network_id { "MyString" }
    original_creation_date { "2024-01-26" }
    original_processed_date { "2024-01-26" }
    original_settled_amount { "9.99" }
    status_date { "2024-01-26" }
    astra_updated_at { "2024-01-26 11:17:34" }
    astra_user_id { "MyString" }
  end
end
