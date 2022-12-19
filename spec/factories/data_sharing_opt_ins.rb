# == Schema Information
#
# Table name: data_sharing_opt_ins
#
#  id                   :bigint           not null, primary key
#  integration_metadata :jsonb
#  last_update_at       :datetime
#  opted_in_at          :datetime
#  opted_out_at         :datetime
#  partner              :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  external_id          :string
#  user_id              :bigint
#
# Indexes
#
#  index_data_sharing_opt_ins_on_user_id              (user_id)
#  index_data_sharing_opt_ins_on_user_id_and_partner  (user_id,partner) UNIQUE
#
FactoryBot.define do
  factory :data_sharing_opt_in do
    integration_metadata { "" }
    last_update_at { "2022-12-19 14:45:44" }
    opted_in_at { "2022-12-19 14:45:44" }
    opted_out_at { "2022-12-19 14:45:44" }
    partner { "MyString" }
    external_id { "MyString" }
    user { "" }
  end
end
