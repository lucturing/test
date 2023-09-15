# == Schema Information
#
# Table name: digital_wallet_tokens
#
#  id                   :bigint           not null, primary key
#  fulfillment          :jsonb            not null
#  status               :string           not null
#  token_requestor_name :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  card_id              :bigint           not null
#  external_id          :string           not null
#  token_requestor_id   :string
#
# Indexes
#
#  index_digital_wallet_tokens_on_card_id               (card_id)
#  index_digital_wallet_tokens_on_card_id_and_status    (card_id,status)
#  index_digital_wallet_tokens_on_external_id           (external_id) UNIQUE
#  index_digital_wallet_tokens_on_token_requestor_name  (token_requestor_name)
#
require 'rails_helper'

RSpec.describe DigitalWalletToken, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
