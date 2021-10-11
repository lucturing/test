require 'rails_helper'

describe Mutations::Admin::RevokeSsnIdempotency do
  let(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:ssn) { '123456789' }
  let(:token) { 'tkn_12345' }
  let(:existing_key) { SecureRandom.uuid }

  describe '#resolve' do
    let(:token_id_api) { class_double('Faraday') }
    let(:first_tokenization_call) { nil }
    let(:second_tokenization_call) { nil }

    before do
      allow(Faraday).to receive(:new).and_return(token_id_api)
      allow(token_id_api).to receive(:post)
        .with(
          '/tokens',
          { type: 'ssn', data: ssn }.to_json,
          { 'Idempotency-Key' => 'system-idempotency-key' }
        )
        .and_return(second_tokenization_call)

      allow(token_id_api).to receive(:delete)
        .with("/tokens/#{token}/idempotency-key/#{existing_key}")
        .and_return(double(success?: true))

      allow(token_id_api).to receive(:post)
        .with(
          '/tokens',
          { type: 'ssn', data: ssn }.to_json,
          { 'Idempotency-Key' => existing_key }
        )
        .and_return(first_tokenization_call)
    end

    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(ssn: '123456789')).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a restricted ssn' do
      let(:first_tokenization_call) do
        double('success', success?: true, body: { id: token }.to_json)
      end
      let(:second_tokenization_call) do
        double(
          'error',
          success?: false,
          body: {
            error_code: TokenId::Ssn::IDEMPOTENCY_ERROR,
            existing_idempotency_key: existing_key
          }.to_json
        )
      end

      it 'returns no errors' do
        expect(subject.resolve(ssn: ssn)).to have_attributes(
          ok: true,
          errors: []
        )
      end
    end

    context 'with an unrestricted ssn' do
      let(:first_tokenization_call) do
        double(
          'error',
          success?: false,
          body: {
            error_code: TokenId::Ssn::IDEMPOTENCY_ERROR,
            existing_idempotency_key: existing_key
          }.to_json
        )
      end
      let(:second_tokenization_call) do
        double('success', success?: true, body: { id: token }.to_json)
      end

      it 'returns no errors' do
        expect(token_id_api).to receive(:delete)
          .with(
            "/tokens/#{token}/idempotency-key/#{TokenId::Ssn::SYSTEM_IDEMPOTENCY_KEY}"
          )
          .and_return(double(success?: true))

        expect(subject.resolve(ssn: ssn)).to have_attributes(
          ok: true,
          errors: []
        )
      end
    end

    context 'with an API error' do
      # let(:first_tokenization_call) do
      #   double(
      #     'success',
      #     success?: false,
      #     body: { error_code: 'InternalServerError' }.to_json
      #   )
      # end
      # let(:second_tokenization_call) do
      #   double(
      #     'success',
      #     success?: false,
      #     body: { error_code: 'InternalServerError' }.to_json
      #   )
      # end
      # it 'returns errors' do
      #   expect(subject.resolve(ssn: ssn)).to have_attributes(
      #     ok: true,
      #     errors: []
      #   )
      # end
    end
  end
end
