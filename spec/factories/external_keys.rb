# == Schema Information
#
# Table name: external_keys
#
#  id             :bigint           not null, primary key
#  client         :string           not null
#  deactivated_at :datetime
#  scope          :string           not null
#  source_type    :string           not null
#  token          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :integer          not null
#
# Indexes
#
#  ext_keys_source_and_scope                (source_id,source_type,client,scope) UNIQUE
#  index_external_keys_on_client_and_scope  (client,scope)
#  index_external_keys_on_deactivated_at    (deactivated_at)
#  index_external_keys_on_token             (token)
#
FactoryBot.define do
  factory :external_key do
    scope { ExternalKey::DEFAULT_SCOPE }
    token { SecureRandom.hex }
    association(:source, factory: :counterparty)
    trait :fbo do
      client { Vault::Client::TP_FBO_KEY }
    end
    trait :miser do
      client { Vault::Client::TP_FBO_KEY }
    end
  end
end
