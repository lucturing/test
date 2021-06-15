# == Schema Information
#
# Table name: accounts
#
#  id                             :bigint           not null, primary key
<<<<<<< HEAD
=======
#  bank_client                    :string           default("miser"), not null
>>>>>>> dfe624c6b4cee64743f16741449f7cd0195d0094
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
<<<<<<< HEAD
=======
#  product_code                   :string           default("personal_checking"), not null
>>>>>>> dfe624c6b4cee64743f16741449f7cd0195d0094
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
<<<<<<< HEAD
=======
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

>>>>>>> dfe624c6b4cee64743f16741449f7cd0195d0094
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
  factory :account do
    sequence :tp_id do |n|
      "tp_#{n}"
    end
    status { 'submitted' }
    mask { 1111 }
    after(:build) do |a|
      u = create(:user, pfm_user: create(:pfm_user))
      p = create(:user, pfm_user: create(:pfm_user))
      owners = [u, p]
      a.account_application =
        create(:account_application, user_ids: owners.map(&:id))
    end

    after(:create) do |a|
      a.account_application.users.map do |owner|
        Accounts::OwnerAssigner.new(account: a, user: owner).process
      end
      a.reload
    end
  end
end
