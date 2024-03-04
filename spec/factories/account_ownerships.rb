# == Schema Information
#
# Table name: account_ownerships
#
#  id              :bigint           not null, primary key
#  role            :string           default("owner")
#  tx_risk_last_1  :integer
#  tx_risk_last_10 :integer
#  tx_risk_last_20 :integer
#  tx_risk_last_5  :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer          not null
#  astra_id        :string
#  tp_owner_id     :string
#  user_id         :integer          not null
#
# Indexes
#
#  index_account_ownerships_on_astra_id                (astra_id)
#  index_account_ownerships_on_tp_owner_id             (tp_owner_id)
#  index_account_ownerships_on_user_id_and_account_id  (user_id,account_id) UNIQUE
#

FactoryBot.define do
  factory :account_ownership do
    user_id { 1 }
    account_id { 1 }
    role { 'owner' }
  end
end
