# == Schema Information
#
# Table name: system_logs
#
#  id          :bigint           not null, primary key
#  context     :string           default("info"), not null
#  data        :jsonb            not null
#  event       :string           not null
#  message     :string
#  object_type :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  object_id   :bigint
#
# Indexes
#
#  index_system_logs_on_event                      (event)
#  index_system_logs_on_object_id_and_object_type  (object_id,object_type)
#
FactoryBot.define do
  factory :system_log do
    event { "MyString" }
    object_id { 1 }
    object_type { "MyString" }
    message { "MyString" }
    data { "" }
    context { "MyString" }
  end
end
