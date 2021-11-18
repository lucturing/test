require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ResubmitAccountApplication do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let!(:original_app) do
    create(
      :account_application,
      bank_client: 'fbo',
      user_ids: [user.id, partner.id]
    )
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) { subject.resolve(id: original_app.id) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        expect(resolve).to eq OpenStruct.new(
             account_application: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'requires arguments' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { resolve }.to_not raise_error
      end

      context 'with valid args' do
        it 'returns the newly resubmitted account_application' do
          expect(
            resolve.account_application.is_a?(AccountApplication)
          ).to eq true
        end

        it 'archives the old account application' do
          expect(original_app.archived_at).to eq nil
          r = resolve
          binding.pry
          expect(original_app.reload.archived_at).to_not eq nil
        end
      end
    end
  end
end
