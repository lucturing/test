require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SubmitAccountApplication do
  let(:user) { create(:user) }
  let(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let!(:upa) { create(:person_application, user: user, external_id: '1234') }
  let!(:ppa) { create(:person_application, user: partner, external_id: '1235') }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve).to eq OpenStruct.new(
             account_application: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ],
             onboarding_status: nil
           )
      end
    end

    context 'with an authenticated user' do
      context 'that has a TP id' do
        it 'returns the expected response if the user already has a pending account app' do
          app = create(:account_application, user_ids: [user.id])
          user.update(onboarding_status: 'pending_partner')
          expect(subject.resolve).to eq OpenStruct.new(
               account_application: app,
               errors: [],
               onboarding_status: 'pending_partner'
             )
        end
      end

      context 'with a team ID' do
        let(:team) { create :team }

        before do
          allow_any_instance_of(
            Vault::Interfaces::Treasury::Apply
          ).to receive_message_chain(:client, :post).and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(
                {
                  status: 200,
                  body: { id: 'abc123', status: 'awaiting_approval' }.to_json
                }
              )
            )
          )
        end

        it 'passes that ID along to the new account application' do
          response = subject.resolve(team_id: team.id)

          expect(subject.resolve).to have_attributes(
            account_application: a_kind_of(AccountApplication),
            errors: [],
            onboarding_status: User::ONBOARDING_STATUSES[:completed]
          )
          expect(response.account_application).to have_attributes(team: team)
        end
      end

      pending
    end
  end

  describe 'integration' do
    before do
      allow_any_instance_of(
        Vault::Interfaces::Treasury::Apply
      ).to receive_message_chain(:client, :post).and_return(
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(
            {
              status: 200,
              body: { id: 'abc123', status: 'awaiting_approval' }.to_json
            }
          )
        )
      )
    end

    let(:mutation_string) do
      <<-GRAPHQL
      mutation submitAccountApplication($input: SubmitAccountApplicationInput!) {
        submitAccountApplication(input: $input) {
          accountApplication {
            id
            status
          }
          onboardingStatus
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(mutation_string, variables: { input: {} }, context: ctx)
    end

    it 'should return the expected response' do
      expect(
        response.data.dig(
          'submitAccountApplication',
          'accountApplication',
          'id'
        )
      ).to be_present
      expect(
        response.data.dig('submitAccountApplication', 'onboardingStatus')
      ).to eq 'completed'
      expect(response.data.dig('submitAccountApplication', 'errors')).to eq []
    end
  end
end
