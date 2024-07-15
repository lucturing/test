RSpec.shared_context 'mock TokenID', shared_context: :metadata do
  let(:mocked_token_id_ssn) do
    instance_double('TokenId::Ssn', tokenize: nil, delete_idempotency: nil)
  end

  let(:mocked_token_id_card_data) do
    instance_double(
      'TokenId::CardData',
      tokenize: nil,
      tokenized_pan: 'tkn_a_fake_pan',
      tokenized_cvv: 'tkn_a_fake_cvv'
    )
  end

  before do
    allow(TokenId::Ssn).to receive(:new).and_return(mocked_token_id_ssn)
    allow(TokenId::CardData).to receive(:new).and_return(
      mocked_token_id_card_data
    )
    allow(TokenId::CardData).to receive(:tokenize).and_return(
      mocked_token_id_card_data
    )
  end
end

RSpec.configure do |config|
  config.include_context 'mock TokenID', mock_token_id: true
end
