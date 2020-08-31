# == Schema Information
#
# Table name: admin_logs
#
#  id              :bigint           not null, primary key
#  action          :string
#  browser         :string
#  ip_address      :string
#  note            :string
#  params          :jsonb
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  admin_id        :integer
#  conversation_id :integer
#
# Indexes
#
#  index_admin_logs_on_admin_id         (admin_id)
#  index_admin_logs_on_conversation_id  (conversation_id)
#

FactoryBot.define do
  factory :admin_log do
    admin_id { 1 }
    browser { "MyString" }
    ip_address { "MyString" }
    controller { "MyString" }
    action { "MyString" }
    params { "" }
    note { "MyString" }
  end
end
