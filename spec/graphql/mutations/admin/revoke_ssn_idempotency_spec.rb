require 'rails_helper'

describe Mutations::Admin::RevokeSsnIdempotency do
  let(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:ssn) { '123456789' }
  let(:token) { 'tkn_12345' }
  let(:existing_key) { SecureRandom.uuid }

  describe '#resolve' do
    let(:faraday) { class_double('Faraday') }
    before do
      allow_any_instance_of(TokenId::Ssn).to receive(:api).and_return(faraday)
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

    context 'with an unrestricted ssn' do
      it 'returns no errors' do
        allow(faraday).to receive(:post).and_return(
          double('first success', success?: true, body: { id: token }.to_json)
        )
        allow(faraday).to receive(:delete).and_return(
          double('delete', success?: true)
        )

        expect(subject.resolve(ssn: ssn)).to have_attributes(
          ok: true,
          errors: []
        )
      end
    end

    context 'with a restricted ssn' do
      it 'returns no errors' do
        allow(faraday).to receive(:post).and_return(
          double(
            'first failure',
            success?: false,
            body: {
              error_code: TokenId::Ssn::IDEMPOTENCY_ERROR,
              existing_idempotency_key: existing_key
            }.to_json
          ),
          double('second success', success?: true, body: { id: token }.to_json)
        )
        allow(faraday).to receive(:delete).and_return(double(success?: true))

        expect(subject.resolve(ssn: ssn)).to have_attributes(
          ok: true,
          errors: []
        )
      end
    end
  end
end
