# == Schema Information
#
# Table name: link_logs
#
#  id         :bigint           not null, primary key
#  data       :jsonb            not null
#  source     :string           default("web")
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
#
# Indexes
#
#  index_link_logs_on_created_at  (created_at)
#  index_link_logs_on_user_id     (user_id)
#

FactoryBot.define do
  factory :link_log do
    user_id { 1 }
    data { "" }
    source { "MyString" }
  end
end
