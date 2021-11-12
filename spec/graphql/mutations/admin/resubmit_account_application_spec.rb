require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ResubmitAccountApplication do
  let(:admin) { create(:admin) }
  let(:user) { create(:user) }
  let(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:original_app) do
    create(:account_application, user_ids: [user.id, partner.id])
  end
  let(:token) { 'tkn_12345' }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    let(:faraday) { class_double('Faraday') }
    before do
      allow_any_instance_of(TokenId::Ssn).to receive(:api).and_return(faraday)
    end
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        expect(
          subject.resolve(id: user.id, field: 'ssn', value: '123456789')
        ).to eq OpenStruct.new(
             account_application: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'requires arguments' do
        allow(faraday).to receive(:post).and_return(
          double('first success', success?: true, body: { id: token }.to_json)
        )
        expect { subject.resolve }.to raise_error ArgumentError
        expect {
          subject.resolve(id: user.id, field: :ssn, value: '123456789')
        }.to_not raise_error
      end
    end
  end
end
