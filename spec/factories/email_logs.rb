# == Schema Information
#
# Table name: email_logs
#
#  id           :bigint           not null, primary key
#  email        :string
#  mailer       :string
#  mailer_class :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer
#
# Indexes
#
#  index_email_logs_on_user_id  (user_id)
#
FactoryBot.define do
  factory :email_log do
    user_id { 1 }
    email { "MyString" }
    mailer_class { "MyString" }
    mailer { "MyString" }
  end
end
