require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ResubmitAccountApplication do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:team) { create :team, members: [user, partner] }

  let!(:original_app) do
    create(:account_application, bank_client: 'fbo', team: team).tap do |obj|
      obj.update(
        person_applications: [
          create(:person_application, user: user),
          create(:person_application, user: partner)
        ]
      )
      obj
    end
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) { subject.resolve(id: original_app.id) }

  before do
    [user, user.onboarding_partner].map do |u|
      u.profile.update(
        date_of_birth: 20.year.ago,
        ssn_token: 'abc123',
        ssn_last_4: '1234'
      )
    end
  end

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

    context 'with an authenticated admin', :include_vault_client do
      it 'requires arguments' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { resolve }.to_not raise_error
      end

      context 'with valid args' do
        before do
          allow_any_instance_of(AccountApplication).to receive(
            :in_progress?
          ).and_return true
        end

        it 'returns the newly resubmitted account_application' do
          expect(
            resolve.account_application.is_a?(AccountApplication)
          ).to eq true
        end

        it 'archives the old account application' do
          expect { resolve }.to(change { original_app.reload.archived_at })
        end

        it 'reuses the original team if specified on app' do
          expect(resolve.account_application.team).to eq team
        end
      end
    end
  end
end
