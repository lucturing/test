require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ResubmitAccountApplication do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let!(:upa) do
    create(
      :person_application,
      bank_client: 'fbo',
      user: user,
      external_id: '1234'
    )
  end
  let!(:ppa) do
    create(
      :person_application,
      bank_client: 'fbo',
      user: partner,
      external_id: '1235'
    )
  end

  let!(:original_app) do
    create(
      :account_application,
      bank_client: 'fbo',
      user_ids: [user.id, partner.id],
      person_application_ids: [ppa.id, upa.id]
    )
  end

  let(:token) { 'tkn_12345' }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) do
    subject.resolve(id: user.id, field: :ssn, value: '123456789')
  end

  let(:allow_faraday) do
    allow(faraday).to receive(:post).and_return(
      double('first success', success?: true, body: { id: token }.to_json)
    )
  end

  describe '#resolve' do
    let(:faraday) { class_double('Faraday') }
    before do
      allow_any_instance_of(TokenId::Ssn).to receive(:api).and_return(faraday)
    end
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        allow_faraday
        expect(resolve).to eq OpenStruct.new(
             account_application: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'requires arguments' do
        allow_faraday
        expect { subject.resolve }.to raise_error ArgumentError
        expect { resolve }.to_not raise_error
      end

      context 'with valid args' do
        it 'safely fails if the user cannot be found' do
          allow_faraday
          expect(
            subject.resolve(id: 1234, field: :ssn, value: '123456789')
          ).to eq OpenStruct.new(
               account_application: nil,
               errors: [
                 path: %w[attributes user],
                 message: 'could not be found'
               ]
             )
        end

        it 'safely fails if the original account_application cannot be found' do
          original_app.update(user_ids: [1234, 5678])
          allow_faraday
          expect(resolve).to eq OpenStruct.new(
               account_application: nil,
               errors: [
                 path: %w[attributes previousAccountApplication],
                 message: 'could not be found'
               ]
             )
        end

        it 'safely fails if the original partner person_application cannot be found' do
          ppa.update(user: user)
          allow_faraday
          expect(resolve).to eq OpenStruct.new(
               account_application: nil,
               errors: [
                 path: %w[attributes partnerApp],
                 message: 'could not be found'
               ]
             )
        end

        it 'returns the newly resubmitted account_application' do
          allow_faraday
          expect(
            resolve.account_application.is_a?(AccountApplication)
          ).to eq true
        end

        it 'archives the old account application' do
          allow_faraday
          expect(original_app.archived_at).to eq nil
          resolve
          expect(original_app.reload.archived_at).to_not eq nil
        end
      end
    end
  end
end
