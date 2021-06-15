# == Schema Information
#
# Table name: check_deposits
#
#  id                      :bigint           not null, primary key
#  amount_in_cents         :integer          not null
#  back_image_file_name    :string
#  canary_reviewer_type    :integer
#  completion_estimate     :datetime
#  front_image_file_name   :string
#  memo                    :string
#  no_error_notify         :boolean          default(FALSE), not null
#  os_name                 :string
#  os_version              :string
#  submitted_at            :datetime
#  to_type                 :string           not null
#  tp_error                :string
#  tp_status               :string
#  transaction_appeared_at :datetime
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  account_id              :integer          not null
#  back_tp_file_id         :string
#  canary_reviewer_id      :integer
#  creator_id              :integer          not null
#  front_tp_file_id        :string
#  to_id                   :integer          not null
#  tp_id                   :string
#
# Indexes
#
#  check_depo_canary_reviewed                       (canary_reviewer_id,canary_reviewer_type)
#  index_check_deposits_on_account_id               (account_id)
#  index_check_deposits_on_creator_id               (creator_id)
#  index_check_deposits_on_to_id_and_to_type        (to_id,to_type)
#  index_check_deposits_on_tp_id                    (tp_id) UNIQUE
#  index_check_deposits_on_tp_status                (tp_status)
#  index_check_deposits_on_transaction_appeared_at  (transaction_appeared_at)
#
FactoryBot.define do
  factory :check_deposit do
    creator_id { 1 }
    to { create(:account) }
    amount_in_cents { 1 }
    memo { 'MyString' }
    tp_id { 'MyString' }
    submitted_at { '2020-10-27 11:54:35' }
  end
end
