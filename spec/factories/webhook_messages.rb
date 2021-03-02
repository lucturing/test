# == Schema Information
#
# Table name: webhook_messages
#
#  id            :bigint           not null, primary key
#  data          :jsonb            not null
#  message       :string           not null
#  processed_at  :datetime
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  api_client_id :integer          not null
#
FactoryBot.define do
  factory :webhook_message do
    api_client_id { 1 }
    message { "MyString" }
    data { "" }
    processed_at { "2021-03-02 13:19:39" }
  end
end
