# == Schema Information
#
# Table name: beta_emails
#
#  id           :bigint           not null, primary key
#  creator_type :string           not null
#  email        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#
# Indexes
#
#  index_beta_emails_on_email  (email)
#
FactoryBot.define do
  factory :beta_email do
    email { "MyString" }
    creator_id { 1 }
    creator_type { "MyString" }
  end
end
