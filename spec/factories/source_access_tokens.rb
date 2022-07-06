# == Schema Information
#
# Table name: source_access_tokens
#
#  id            :bigint           not null, primary key
#  active        :boolean
#  added_at      :datetime
#  deleted_at    :datetime
#  needs_deleted :boolean
#  source_type   :string
#  token         :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  client_id     :string           not null
#  source_id     :integer
#
# Indexes
#
#  index_source_access_tokens_on_token  (token) UNIQUE
#
FactoryBot.define do
  factory :source_access_token do
    token { "MyString" }
    client_id { "MyString" }
    added_at { "2022-07-06 09:42:03" }
  end
end
