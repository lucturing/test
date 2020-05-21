# == Schema Information
#
# Table name: sms_logs
#
#  id           :bigint           not null, primary key
#  message      :string           not null
#  phone_number :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  recipient_id :integer          not null
#
# Indexes
#
#  index_sms_logs_on_recipient_id  (recipient_id)
#

FactoryBot.define do
  factory :sms_log do
    recipient { create(:user) }
    phone_number { '1231231234' }
    message { "MyString" }
  end
end
