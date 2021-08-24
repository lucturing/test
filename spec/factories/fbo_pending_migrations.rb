# == Schema Information
#
# Table name: accounts
#
#  id                             :bigint           not null, primary key
#  bank_client                    :string           default("miser"), not null
#  bill_reserve_target_in_cents   :integer          default(0), not null
#  bill_reserve_window_days       :integer          default(14), not null
#  cards_issued_at                :datetime
#  close_requested_at             :datetime
#  close_requester_type           :string
#  closed_at                      :datetime
#  closed_for_fraud               :boolean          default(FALSE), not null
#  closer_type                    :string
#  closure_reason                 :string
#  demo                           :boolean          default(FALSE), not null
#  first_ach_deposit_available_at :datetime
#  first_ach_deposit_posted_at    :datetime
#  first_ach_deposit_processed_at :datetime
#  first_debited_at               :datetime
#  first_transaction_at           :datetime
#  initially_funded_at            :datetime
#  last_available_balance         :integer          default(0), not null
#  last_balance_updates_at        :datetime
#  last_current_balance           :integer          default(0), not null
#  last_transaction_posted_at     :datetime
#  last_updated_at                :datetime
#  mask                           :integer
#  name                           :string
#  possible_close_date            :date
#  product_code                   :string           default("personal_checking"), not null
#  status                         :string           not null
#  tp_funded                      :boolean
#  tp_locked                      :boolean
#  tp_type                        :string
#  created_at                     :datetime
#  updated_at                     :datetime
#  account_application_id         :integer          not null
#  close_requester_id             :integer
#  closer_id                      :integer
#  tp_id                          :string           not null
#
# Indexes
#
#  index_accounts_on_account_application_id  (account_application_id)
#  index_accounts_on_cards_issued_at         (cards_issued_at)
#  index_accounts_on_close_requested_at      (close_requested_at)
#  index_accounts_on_closed_at               (closed_at)
#  index_accounts_on_closed_for_fraud        (closed_for_fraud)
#  index_accounts_on_demo                    (demo)
#  index_accounts_on_first_debited_at        (first_debited_at)
#  index_accounts_on_first_transaction_at    (first_transaction_at)
#  index_accounts_on_last_updated_at         (last_updated_at)
#  index_accounts_on_tp_id                   (tp_id) UNIQUE
#

FactoryBot.define do
  factory :fbo_pending_migration do
    association(:user)
    association(:account)

    trait :opted_in do
      completed_at { Time.current }
      ssn_token { "tkn_#{SecureRandom.hex(4)}" }
      ssn_last_4 { (SecureRandom.rand).to_s.last(4) }
    end
  end
end
