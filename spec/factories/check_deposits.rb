# == Schema Information
#
# Table name: check_deposits
#
#  id                    :bigint           not null, primary key
#  amount_in_cents       :integer          not null
#  back_image_file_name  :string
#  front_image_file_name :string
#  memo                  :string
#  submitted_at          :datetime
#  to_type               :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  creator_id            :integer          not null
#  to_id                 :integer          not null
#  tp_id                 :string
#
# Indexes
#
#  index_check_deposits_on_creator_id         (creator_id)
#  index_check_deposits_on_to_id_and_to_type  (to_id,to_type)
#  index_check_deposits_on_tp_id              (tp_id) UNIQUE
#
FactoryBot.define do
  factory :check_deposit do
    creator_id { 1 }
    to_id { 1 }
    to_type { "MyString" }
    amount_in_cents { 1 }
    memo { "MyString" }
    front_image_url { "MyString" }
    back_image_url { "MyString" }
    tp_id { "MyString" }
    submitted_at { "2020-10-27 11:54:35" }
  end
end
