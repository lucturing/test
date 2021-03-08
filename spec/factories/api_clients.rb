# == Schema Information
#
# Table name: api_clients
#
#  id            :bigint           not null, primary key
#  client_secret :string           not null
#  name          :string           not null
#  webhook_url   :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  client_id     :string           not null
#
# Indexes
#
#  index_api_clients_on_client_id                    (client_id) UNIQUE
#  index_api_clients_on_client_id_and_client_secret  (client_id,client_secret)
#  index_api_clients_on_client_secret                (client_secret) UNIQUE
#
FactoryBot.define do
  factory :api_client do
    name { Faker::Name.first_name }
    client_id { SecureRandom.hex }
    client_secret { SecureRandom.hex }
  end
end
