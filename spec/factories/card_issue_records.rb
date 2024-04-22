# == Schema Information
#
# Table name: card_issue_records
#
#  id                        :bigint           not null, primary key
#  disable_processing_set_at :datetime
#  fee_code                  :string
#  fee_override_reason       :string
#  idempotency_key           :string
#  notifications_sent_at     :datetime
#  processed_at              :datetime
#  skip_notifications        :boolean          default(FALSE)
#  template                  :string           default("standard"), not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :integer
#  card_id                   :integer
#  card_product_id           :integer
#  companion_id              :integer
#  replaces_card_id          :integer
#  user_id                   :integer
#
# Indexes
#
#  index_card_issue_records_on_account_id_and_user_id  (account_id,user_id)
#  index_card_issue_records_on_card_id                 (card_id)
#  index_card_issue_records_on_idempotency_key         (idempotency_key) UNIQUE
#
FactoryBot.define do
  factory :card_issue_record do
    account_id { 1 }
    user_id { 1 }
    idempotency_key { SecureRandom.hex }
    processed_at { '2020-11-30 10:19:36' }

    trait :with_card do
      account { create(:account) }
      user { create(:user) }
      card { create(:card, account: account, user: user) }
    end
  end
end
